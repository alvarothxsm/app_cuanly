import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

import '../core/date_labels.dart';
import '../core/supabase_client.dart';
import '../core/supabase_diagnostics.dart';
import 'product_service.dart';
import 'report_service.dart';

class SaleSaveException implements Exception {
  const SaleSaveException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Records product sales and DP payments so product status, dashboard counts,
/// and monthly reports stay in sync.
class SaleService {
  const SaleService();

  /// Records one sold unit and inserts a matching sales transaction.
  Future<void> recordSale(Product product, {DateTime? date}) async {
    final saleDate = date ?? DateTime.now();
    _requireUserId();
    if (product.stock <= 0) {
      throw const SaleSaveException('Stok produk sudah habis.');
    }

    final newStock = product.stock - 1;
    final soldOut = newStock == 0;
    final newStatus = soldOut ? ProductStatus.sold : ProductStatus.available;
    _requirePurchasePrice(product);

    if (!isSupabaseConfigured) {
      await const ProductService().updateSaleState(
        id: product.id,
        stock: newStock,
        status: newStatus,
        clearImage: soldOut,
      );
      if (soldOut) {
        await const ProductService().deleteProductImage(product.imageUrl);
      }
      return;
    }

    Object? insertedTransactionId;
    try {
      final rows = await supabase
          .from('transactions')
          .insert({
            'month': formatMonthYearId(saleDate),
            'revenue': product.price,
            'cogs': product.purchasePrice,
            'expense': 0,
            'dp_received': 0,
            'dp_outstanding': 0,
            'note': 'Penjualan ${product.name}',
            'created_at': saleDate.toUtc().toIso8601String(),
          })
          .select('id');
      if (rows.isEmpty) {
        throw SaleSaveException(
          describeAffectedZeroRows(
            action: 'mencatat transaksi penjualan',
            table: 'transactions',
          ),
        );
      }
      insertedTransactionId = rows.first['id'];
    } on PostgrestException catch (error) {
      throw SaleSaveException(
        describeSupabaseError(
          error,
          action: 'mencatat transaksi penjualan',
          table: 'transactions',
          expectedColumns: transactionTableColumns,
        ),
      );
    } catch (error) {
      if (error is SaleSaveException) rethrow;
      throw SaleSaveException(
        'Gagal mencatat transaksi penjualan pada tabel public.transactions: $error',
      );
    }

    try {
      await const ProductService().updateSaleState(
        id: product.id,
        stock: newStock,
        status: newStatus,
        clearImage: soldOut,
      );
    } catch (error) {
      await _deleteInsertedTransaction(insertedTransactionId);
      throw SaleSaveException(
        '${_productErrorDetail(error)} Transaksi penjualan dibatalkan agar stok dan laporan '
        'tetap konsisten.',
      );
    }

    if (soldOut) {
      await const ProductService().deleteProductImage(product.imageUrl);
    }
    ReportService.clearCache();
  }

  /// Records a down payment, moving the product to DP status.
  Future<void> recordDp(
    Product product, {
    required int downPayment,
    DateTime? date,
    String customerName = '',
    String customerPhone = '',
    DateTime? dueDate,
  }) async {
    if (product.price <= 0) {
      throw const SaleSaveException('Harga jual produk belum diatur.');
    }
    if (downPayment <= 0) {
      throw const SaleSaveException('Nominal DP harus lebih dari 0.');
    }
    if (downPayment >= product.price) {
      throw const SaleSaveException('DP harus kurang dari harga jual produk.');
    }

    final dpDate = date ?? DateTime.now();
    _requireUserId();

    if (product.stock <= 0) {
      throw const SaleSaveException('Stok produk sudah habis.');
    }

    _requirePurchasePrice(product);

    final remaining = product.price - downPayment;
    final newStock = product.stock - 1;

    if (!isSupabaseConfigured) {
      await const ProductService().updateSaleState(
        id: product.id,
        stock: newStock,
        status: ProductStatus.dp,
        dpPaid: downPayment,
        dpRemaining: remaining,
        customerName: customerName.trim(),
        customerPhone: customerPhone.trim(),
        dpDueDate: dueDate,
      );
      return;
    }

    Object? insertedTransactionId;
    try {
      final rows = await supabase
          .from('transactions')
          .insert({
            'month': formatMonthYearId(dpDate),
            // Penjualan dan HPP baru dicatat saat DP lunas.
            'revenue': 0,
            'cogs': 0,
            'expense': 0,
            'dp_received': downPayment,
            'dp_outstanding': remaining,
            'note': 'DP ${product.name}',
            'created_at': dpDate.toUtc().toIso8601String(),
          })
          .select('id');
      if (rows.isEmpty) {
        throw SaleSaveException(
          describeAffectedZeroRows(
            action: 'mencatat transaksi DP',
            table: 'transactions',
          ),
        );
      }
      insertedTransactionId = rows.first['id'];
    } on PostgrestException catch (error) {
      throw SaleSaveException(
        describeSupabaseError(
          error,
          action: 'mencatat transaksi DP',
          table: 'transactions',
          expectedColumns: transactionTableColumns,
        ),
      );
    } catch (error) {
      if (error is SaleSaveException) rethrow;
      throw SaleSaveException(
        'Gagal mencatat transaksi DP pada tabel public.transactions: $error',
      );
    }

    try {
      await const ProductService().updateSaleState(
        id: product.id,
        stock: newStock,
        status: ProductStatus.dp,
        dpPaid: downPayment,
        dpRemaining: remaining,
        customerName: customerName.trim(),
        customerPhone: customerPhone.trim(),
        dpDueDate: dueDate,
      );
    } catch (error) {
      await _deleteInsertedTransaction(insertedTransactionId);
      throw SaleSaveException(
        '${_productErrorDetail(error)} Transaksi DP dibatalkan agar stok dan status produk '
        'tetap konsisten.',
      );
    }

    ReportService.clearCache();
  }

  /// Applies a DP payment (partial or full settlement) to a DP product.
  Future<void> payDp(
    Product product, {
    required int amount,
    DateTime? date,
    String? customerName,
    String? customerPhone,
    DateTime? dueDate,
  }) async {
    final remaining = _dpRemaining(product);
    if (remaining <= 0) {
      throw const SaleSaveException('Tidak ada sisa DP yang perlu dibayar.');
    }
    if (amount <= 0) {
      throw const SaleSaveException('Nominal pembayaran harus lebih dari 0.');
    }
    if (amount > remaining) {
      throw const SaleSaveException('Pembayaran tidak boleh melebihi sisa DP.');
    }

    final paymentDate = date ?? DateTime.now();
    _requireUserId();
    if (amount == remaining) _requirePurchasePrice(product);

    final newRemaining = remaining - amount;
    final newPaid = product.dpPaid + amount;
    final settled = newRemaining == 0;
    // Stok sudah dikurangi saat DP dicatat, jadi sisa unit tetap bisa dijual.
    final backOnSale = settled && product.stock > 0;
    final soldOut = settled && product.stock <= 0;

    await const ProductService().updateSaleState(
      id: product.id,
      stock: product.stock,
      status: backOnSale
          ? ProductStatus.available
          : soldOut
          ? ProductStatus.sold
          : ProductStatus.dp,
      dpPaid: backOnSale ? 0 : newPaid,
      dpRemaining: newRemaining,
      customerName: backOnSale
          ? ''
          : (customerName ?? product.customerName).trim(),
      customerPhone: backOnSale
          ? ''
          : (customerPhone ?? product.customerPhone).trim(),
      dpDueDate: dueDate ?? product.dpDueDate,
      clearImage: soldOut,
    );
    if (!isSupabaseConfigured) {
      if (soldOut) {
        await const ProductService().deleteProductImage(product.imageUrl);
      }
      return;
    }

    try {
      await _updateDpTransaction(
        product: product,
        totalPaid: newPaid,
        remaining: newRemaining,
        date: paymentDate,
      );
      if (soldOut) {
        await const ProductService().deleteProductImage(product.imageUrl);
      }
    } catch (error) {
      try {
        await const ProductService().updateSaleState(
          id: product.id,
          stock: product.stock,
          status: product.status,
          dpPaid: product.dpPaid,
          dpRemaining: product.dpRemaining,
          customerName: product.customerName,
          customerPhone: product.customerPhone,
          dpDueDate: product.dpDueDate,
        );
      } catch (rollbackError) {
        logCuanlyWarning(
          'Gagal mengembalikan status produk setelah error transaksi DP: '
          '$rollbackError',
        );
      }
      throw SaleSaveException(
        '${_errorDetail(error)} Perubahan status produk dikembalikan.',
      );
    }
    ReportService.clearCache();
  }

  void _requireUserId() {
    if (!isSupabaseConfigured) return;
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) {
      throw const SaleSaveException(
        'Sesi tidak ditemukan. Silakan masuk ulang.',
      );
    }
  }

  /// Saves DP progress. Revenue and HPP are recorded once, on the date the
  /// DP is fully paid.
  Future<void> _updateDpTransaction({
    required Product product,
    required int totalPaid,
    required int remaining,
    required DateTime date,
  }) async {
    final note = 'DP ${product.name}';
    Object? saleId;
    try {
      final found = await supabase
          .from('transactions')
          .select('id,revenue')
          .eq('note', note)
          .gt('dp_outstanding', 0)
          .order('created_at', ascending: false)
          .limit(1);
      final matches = (found as List).cast<Map<String, dynamic>>();
      // Data DP lama sudah mencatat penjualan di awal; jangan dihitung lagi.
      final alreadyCounted =
          matches.isNotEmpty && ((matches.first['revenue'] as num?) ?? 0) > 0;

      if (remaining == 0 && !alreadyCounted) {
        saleId = await _insertDpRow(
          date: date,
          note: 'Penjualan ${product.name}',
          revenue: totalPaid,
          cogs: product.purchasePrice,
        );
      }

      if (matches.isEmpty) {
        await _insertDpRow(
          date: date,
          note: note,
          dpReceived: totalPaid,
          dpOutstanding: remaining,
        );
        return;
      }

      final updated = await supabase
          .from('transactions')
          .update({'dp_received': totalPaid, 'dp_outstanding': remaining})
          .eq('id', matches.first['id'])
          .select('id');
      if (updated.isEmpty) {
        throw SaleSaveException(
          describeAffectedZeroRows(
            action: 'memperbarui transaksi DP',
            table: 'transactions',
          ),
        );
      }
    } on PostgrestException catch (error) {
      await _deleteInsertedTransaction(saleId);
      throw SaleSaveException(
        describeSupabaseError(
          error,
          action: 'memperbarui transaksi DP',
          table: 'transactions',
          expectedColumns: transactionTableColumns,
        ),
      );
    } catch (error) {
      await _deleteInsertedTransaction(saleId);
      rethrow;
    }
  }

  Future<Object?> _insertDpRow({
    required DateTime date,
    required String note,
    int revenue = 0,
    int cogs = 0,
    int dpReceived = 0,
    int dpOutstanding = 0,
  }) async {
    final rows = await supabase
        .from('transactions')
        .insert({
          'month': formatMonthYearId(date),
          'revenue': revenue,
          'cogs': cogs,
          'expense': 0,
          'dp_received': dpReceived,
          'dp_outstanding': dpOutstanding,
          'note': note,
          'created_at': date.toUtc().toIso8601String(),
        })
        .select('id');
    if (rows.isEmpty) {
      throw SaleSaveException(
        describeAffectedZeroRows(
          action: 'mencatat transaksi pembayaran DP',
          table: 'transactions',
        ),
      );
    }
    return rows.first['id'];
  }

  void _requirePurchasePrice(Product product) {
    if (!isSupabaseConfigured || product.purchasePrice > 0) return;
    throw const SaleSaveException(
      'Harga beli (modal) belum diisi. Buka menu > lalu Edit produk.',
    );
  }

  Future<void> _deleteInsertedTransaction(Object? id) async {
    if (!isSupabaseConfigured || id == null) return;
    try {
      final rows = await supabase
          .from('transactions')
          .delete()
          .eq('id', id)
          .select('id');
      if (rows.isEmpty) {
        logCuanlyWarning(
          'Rollback transaksi id "$id" tidak menghapus baris apa pun '
          '(kemungkinan ditolak RLS/policy).',
        );
      }
    } catch (error) {
      logCuanlyWarning('Gagal menghapus transaksi rollback id "$id": $error');
    }
  }
}

String _productErrorDetail(Object error) =>
    error is ProductSaveException ? error.message : error.toString();

String _errorDetail(Object error) =>
    error is SaleSaveException ? error.message : error.toString();

int _dpRemaining(Product product) {
  final raw = product.dpRemaining > 0
      ? product.dpRemaining
      : product.price - product.dpPaid;
  return raw < 0 ? 0 : raw;
}
