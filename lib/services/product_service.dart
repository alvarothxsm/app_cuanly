import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart'
    show FileOptions, PostgrestException;

import '../core/supabase_client.dart';
import '../core/supabase_diagnostics.dart';

enum ProductStatus { available, dp, sold }

class Product {
  final String id;
  final String name;
  final String variant;
  final String category;
  final int purchasePrice;
  final String? imageUrl;
  final int price;
  final int stock;
  final ProductStatus status;
  final int dpPaid;
  final int dpRemaining;
  final String customerName;
  final String customerPhone;
  final DateTime? dpDueDate;
  final DateTime? createdAt;

  const Product({
    required this.id,
    required this.name,
    required this.variant,
    this.category = '',
    this.purchasePrice = 0,
    this.imageUrl,
    required this.price,
    required this.stock,
    required this.status,
    this.dpPaid = 0,
    this.dpRemaining = 0,
    this.customerName = '',
    this.customerPhone = '',
    this.dpDueDate,
    this.createdAt,
  });

  factory Product.fromMap(Map<String, dynamic> m) {
    final statusRaw = (m['status'] ?? 'available').toString().toLowerCase();
    final status = switch (statusRaw) {
      'dp' || 'pending_dp' => ProductStatus.dp,
      'sold' || 'terjual' => ProductStatus.sold,
      _ => ProductStatus.available,
    };
    final rawVariant = (m['variant'] ?? m['varian'] ?? '').toString().trim();
    final rawCategory = (m['category'] ?? '').toString().trim();
    final category = rawCategory.isNotEmpty ? rawCategory : rawVariant;
    final variant = rawVariant.isNotEmpty ? rawVariant : category;
    return Product(
      id: (m['id'] ?? '').toString(),
      name: (m['name'] ?? m['nama'] ?? '-').toString(),
      variant: variant,
      category: category,
      purchasePrice: _toInt(m['purchase_price']),
      imageUrl: _optionalString(m['image_url']),
      price: _toInt(m['price'] ?? m['harga']),
      stock: _toInt(m['stock'] ?? m['stok']),
      status: status,
      dpPaid: _toInt(m['dp_paid'] ?? m['dp']),
      dpRemaining: _toInt(m['dp_remaining'] ?? m['sisa_dp']),
      customerName: _optionalString(m['customer_name']) ?? '',
      customerPhone: _optionalString(m['customer_phone']) ?? '',
      dpDueDate: _toDate(m['dp_due_date']),
      createdAt: _toDate(m['created_at'] ?? m['tanggal']),
    );
  }

  String get displayCategory =>
      category.trim().isNotEmpty ? category.trim() : variant.trim();

  Product copyWith({
    String? name,
    String? variant,
    String? category,
    int? purchasePrice,
    String? imageUrl,
    bool clearImage = false,
    int? price,
    int? stock,
    ProductStatus? status,
    int? dpPaid,
    int? dpRemaining,
    String? customerName,
    String? customerPhone,
    DateTime? dpDueDate,
    DateTime? createdAt,
  }) {
    return Product(
      id: id,
      name: name ?? this.name,
      variant: variant ?? this.variant,
      category: category ?? this.category,
      purchasePrice: purchasePrice ?? this.purchasePrice,
      imageUrl: clearImage ? null : (imageUrl ?? this.imageUrl),
      price: price ?? this.price,
      stock: stock ?? this.stock,
      status: status ?? this.status,
      dpPaid: dpPaid ?? this.dpPaid,
      dpRemaining: dpRemaining ?? this.dpRemaining,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      dpDueDate: dpDueDate ?? this.dpDueDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  String get priceLabel => formatRupiah(price);
  String get stockLabel => switch (status) {
    ProductStatus.dp =>
      dpRemaining > 0
          ? 'DP ${_shortRp(dpPaid)} · Sisa ${_shortRp(dpRemaining)}'
          : 'Menunggu pelunasan',
    ProductStatus.sold => 'Lunas',
    ProductStatus.available => 'Stok $stock',
  };
  String get badge => switch (status) {
    ProductStatus.available => 'Tersedia',
    ProductStatus.dp => 'DP',
    ProductStatus.sold => 'Terjual',
  };
}

class ProductSaveException implements Exception {
  const ProductSaveException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ProductLoadException implements Exception {
  const ProductLoadException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ProductService {
  const ProductService();

  /// Storage bucket for product photos. The bucket is optional; when it is not
  /// present the product is still saved without a photo.
  static const productImageBucket = String.fromEnvironment(
    'SUPABASE_PRODUCT_BUCKET',
    defaultValue: 'product-images',
  );

  static List<Product>? _cache;
  static List<Product>? _demoStore;
  static int _epoch = 0;

  static List<Product> get _demoProducts =>
      _demoStore ??= List<Product>.of(demoProducts);

  /// Drops cached rows. Called on logout so another account starts empty.
  static void clearCache() {
    _cache = null;
    _epoch++;
  }

  /// Adds a product for the signed-in user.
  ///
  /// Demo mode keeps changes in memory so the app stays usable while previewing.
  Future<void> createProduct({
    required String name,
    required String category,
    required int purchasePrice,
    required int price,
    required int stock,
    required DateTime date,
    String? imageUrl,
  }) async {
    if (!isSupabaseConfigured) {
      final resolvedCategory = category.trim();
      _demoProducts.insert(
        0,
        Product(
          id: 'demo-${DateTime.now().microsecondsSinceEpoch}',
          name: name.trim(),
          variant: resolvedCategory,
          category: resolvedCategory,
          purchasePrice: purchasePrice,
          imageUrl: imageUrl,
          price: price,
          stock: stock,
          status: ProductStatus.available,
          createdAt: date,
        ),
      );
      return;
    }

    _requireUserId();

    final resolvedCategory = category.trim();
    final basePayload = <String, dynamic>{
      'name': name.trim(),
      'variant': resolvedCategory,
      'price': price,
      'stock': stock,
      'status': ProductStatus.available.name,
      'created_at': date.toUtc().toIso8601String(),
    };

    try {
      final rows = await supabase
          .from('products')
          .insert({
            ...basePayload,
            'category': resolvedCategory,
            'purchase_price': purchasePrice,
            'image_url': imageUrl,
          })
          .select('id');
      if (rows.isEmpty) {
        throw ProductSaveException(
          describeAffectedZeroRows(
            action: 'menyimpan produk',
            table: 'products',
          ),
        );
      }
    } on PostgrestException catch (error) {
      throw ProductSaveException(
        describeSupabaseError(
          error,
          action: 'menyimpan produk',
          table: 'products',
          expectedColumns: productTableColumns,
        ),
      );
    }
    clearCache();
  }

  /// Updates an existing product owned by the signed-in user.
  Future<void> updateProduct({
    required String id,
    required String name,
    required String category,
    required int purchasePrice,
    required int price,
    required int stock,
    required DateTime date,
    String? imageUrl,
    ProductStatus? status,
  }) async {
    if (!isSupabaseConfigured) {
      final index = _demoProducts.indexWhere((product) => product.id == id);
      if (index >= 0) {
        final resolvedCategory = category.trim();
        _demoProducts[index] = _demoProducts[index].copyWith(
          name: name.trim(),
          variant: resolvedCategory,
          category: resolvedCategory,
          purchasePrice: purchasePrice,
          imageUrl: imageUrl,
          clearImage: imageUrl == null,
          price: price,
          stock: stock,
          status: status,
          createdAt: date,
        );
      }
      return;
    }

    _requireUserId();

    final resolvedCategory = category.trim();
    final basePayload = <String, dynamic>{
      'name': name.trim(),
      'variant': resolvedCategory,
      'price': price,
      'stock': stock,
      'created_at': date.toUtc().toIso8601String(),
    };

    try {
      final rows = await supabase
          .from('products')
          .update({
            ...basePayload,
            'category': resolvedCategory,
            'purchase_price': purchasePrice,
            'image_url': imageUrl,
            'status': ?status?.name,
          })
          .eq('id', id)
          .select('id');
      if (rows.isEmpty) {
        throw ProductSaveException(
          describeAffectedZeroRows(
            action: 'memperbarui produk',
            table: 'products',
          ),
        );
      }
    } on PostgrestException catch (error) {
      throw ProductSaveException(
        describeSupabaseError(
          error,
          action: 'memperbarui produk',
          table: 'products',
          expectedColumns: productTableColumns,
        ),
      );
    }
    clearCache();
  }

  /// Deletes a product owned by the signed-in user.
  Future<void> deleteProduct(String id) async {
    if (!isSupabaseConfigured) {
      _demoProducts.removeWhere((product) => product.id == id);
      return;
    }

    _requireUserId();

    try {
      final rows = await supabase
          .from('products')
          .delete()
          .eq('id', id)
          .select('id');
      if (rows.isEmpty) {
        throw ProductSaveException(
          describeAffectedZeroRows(
            action: 'menghapus produk',
            table: 'products',
          ),
        );
      }
    } on PostgrestException catch (error) {
      throw ProductSaveException(
        describeSupabaseError(
          error,
          action: 'menghapus produk',
          table: 'products',
          expectedColumns: productTableColumns,
        ),
      );
    }
    clearCache();
  }

  /// Updates stock, sale status, and optional DP figures for a product.
  Future<void> updateSaleState({
    required String id,
    required int stock,
    required ProductStatus status,
    int? dpPaid,
    int? dpRemaining,
    String? customerName,
    String? customerPhone,
    DateTime? dpDueDate,
    bool clearImage = false,
  }) async {
    if (!isSupabaseConfigured) {
      final index = _demoProducts.indexWhere((product) => product.id == id);
      if (index < 0) {
        logCuanlyWarning(
          'Produk demo dengan id "$id" tidak ditemukan saat memperbarui status.',
        );
        return;
      }
      _demoProducts[index] = _demoProducts[index].copyWith(
        stock: stock,
        status: status,
        dpPaid: dpPaid,
        dpRemaining: dpRemaining,
        customerName: customerName,
        customerPhone: customerPhone,
        dpDueDate: dpDueDate,
        clearImage: clearImage,
      );
      return;
    }

    _requireUserId();

    final basePayload = <String, dynamic>{
      'stock': stock,
      'status': status.name,
    };
    final payload = <String, dynamic>{
      ...basePayload,
      'dp_paid': ?dpPaid,
      'dp_remaining': ?dpRemaining,
      'customer_name': ?customerName,
      'customer_phone': ?customerPhone,
      if (dpDueDate != null) 'dp_due_date': _dateOnly(dpDueDate),
      if (clearImage) 'image_url': null,
    };
    try {
      final rows = await supabase
          .from('products')
          .update(payload)
          .eq('id', id)
          .select('id');
      if (rows.isEmpty) {
        throw ProductSaveException(
          describeAffectedZeroRows(
            action: 'memperbarui status produk',
            table: 'products',
          ),
        );
      }
    } on PostgrestException catch (error) {
      throw ProductSaveException(
        describeSupabaseError(
          error,
          action: 'memperbarui status produk',
          table: 'products',
          expectedColumns: productTableColumns,
        ),
      );
    }
    clearCache();
  }

  void _requireUserId() {
    if (supabase.auth.currentUser?.id == null) {
      throw const ProductSaveException(
        'Sesi tidak ditemukan. Silakan masuk ulang.',
      );
    }
  }

  /// Deletes a previously uploaded product photo from storage when possible.
  ///
  /// Storage cleanup is best effort so product data and sales history stay
  /// intact even if the bucket or the file is already gone.
  Future<void> deleteProductImage(String? imageUrl) async {
    if (!isSupabaseConfigured) return;
    final path = _storagePathFromImageUrl(imageUrl);
    if (path == null) return;
    try {
      await supabase.storage.from(productImageBucket).remove([path]);
    } catch (error) {
      // Keep the product/sale flow successful; only the stored photo is gone.
      logCuanlyWarning('Gagal menghapus foto produk dari storage: $error');
    }
  }

  /// Uploads a product photo and returns its public URL.
  ///
  /// Returns `null` when Supabase is not configured or the user is not signed
  /// in. Storage errors are rethrown so the caller can decide whether to keep
  /// saving the product without a photo.
  Future<String?> uploadProductImage({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (!isSupabaseConfigured) return null;

    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return null;

    final extension = _imageExtension(fileName);
    final path = '$userId/${DateTime.now().millisecondsSinceEpoch}.$extension';
    await supabase.storage
        .from(productImageBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: _contentTypeFor(extension),
            upsert: true,
          ),
        );
    return supabase.storage.from(productImageBucket).getPublicUrl(path);
  }

  /// Units already sold per product id, counted from the sales history.
  /// Sales are matched by product name, from the product's entry date onward.
  Future<Map<String, int>> fetchSoldUnits(List<Product> products) async {
    if (!isSupabaseConfigured || products.isEmpty) return const {};
    try {
      final rows = await supabase
          .from('transactions')
          .select('note,revenue,created_at')
          .gt('revenue', 0);
      final sales = (rows as List).cast<Map<String, dynamic>>();
      return {
        for (final product in products)
          product.id: sales.where((row) {
            if (row['note'] != 'Penjualan ${product.name}') return false;
            final added = product.createdAt?.toLocal();
            final sold = DateTime.tryParse('${row['created_at']}')?.toLocal();
            if (added == null || sold == null) return true;
            return !sold.isBefore(DateTime(added.year, added.month, added.day));
          }).length,
      };
    } catch (error) {
      // Daftar produk tetap tampil walau riwayat gagal dimuat.
      logCuanlyWarning('Gagal memuat riwayat penjualan: $error');
      return const {};
    }
  }

  Future<List<Product>> fetchProducts({bool forceRefresh = false}) async {
    if (!isSupabaseConfigured) return List<Product>.unmodifiable(_demoProducts);
    if (!forceRefresh && _cache != null) return _cache!;
    final epoch = _epoch;
    try {
      final rows = await supabase
          .from('products')
          .select()
          .order('created_at', ascending: false);
      final list = (rows as List)
          .cast<Map<String, dynamic>>()
          .map(Product.fromMap)
          .toList();
      // Do not repopulate the cache if the session changed mid-request.
      if (epoch == _epoch) _cache = list;
      return list;
    } on PostgrestException catch (error) {
      throw ProductLoadException(
        describeSupabaseError(
          error,
          action: 'memuat produk',
          table: 'products',
          expectedColumns: productTableColumns,
        ),
      );
    }
  }
}

const demoProducts = <Product>[
  Product(
    id: '1',
    name: 'james bogies',
    variant: 'Hitam · L',
    category: 'james boogie',
    price: 720000,
    stock: 3,
    status: ProductStatus.available,
  ),
  Product(
    id: '2',
    name: 'stone island parka',
    variant: 'Putih · 42',
    category: 'stone island',
    price: 900000,
    stock: 1,
    status: ProductStatus.sold,
  ),
  Product(
    id: '3',
    name: 'prung jacket',
    variant: 'Navy · M',
    category: 'jacket all',
    price: 480000,
    stock: 1,
    status: ProductStatus.dp,
    dpPaid: 200000,
    dpRemaining: 280000,
  ),
  Product(
    id: '4',
    name: 'tshirt lads club',
    variant: 'Abu · XL',
    category: 'tshirt',
    price: 180000,
    stock: 0,
    status: ProductStatus.sold,
  ),
  Product(
    id: '5',
    name: 'Adidas Spezial',
    variant: 'Hitam · size 40',
    category: 'Sepatu',
    price: 720000,
    stock: 3,
    status: ProductStatus.available,
  ),
];

int _toInt(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse((v ?? '').toString()) ?? 0;
}

DateTime? _toDate(Object? v) {
  if (v == null) return null;
  if (v is DateTime) return v;
  return DateTime.tryParse(v.toString());
}

String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String? _optionalString(Object? v) {
  final value = (v ?? '').toString().trim();
  return value.isEmpty ? null : value;
}

String? _storagePathFromImageUrl(String? imageUrl) {
  final raw = (imageUrl ?? '').trim();
  if (raw.isEmpty) return null;
  final uri = Uri.tryParse(raw);
  if (uri == null) return null;
  final segments = uri.pathSegments;
  final bucketIndex = segments.indexOf(ProductService.productImageBucket);
  if (bucketIndex < 0 || bucketIndex >= segments.length - 1) return null;
  return segments.sublist(bucketIndex + 1).join('/');
}

String _imageExtension(String fileName) {
  final dot = fileName.lastIndexOf('.');
  if (dot < 0 || dot == fileName.length - 1) return 'jpg';
  final extension = fileName.substring(dot + 1).toLowerCase();
  return switch (extension) {
    'jpg' || 'jpeg' || 'png' || 'webp' || 'heic' => extension,
    _ => 'jpg',
  };
}

String _contentTypeFor(String extension) => switch (extension) {
  'png' => 'image/png',
  'webp' => 'image/webp',
  'heic' => 'image/heic',
  _ => 'image/jpeg',
};

String formatRupiah(int value) {
  final s = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final posFromEnd = s.length - i;
    buf.write(s[i]);
    if (posFromEnd > 1 && posFromEnd % 3 == 1) buf.write('.');
  }
  return '${value < 0 ? '-' : ''}Rp $buf';
}

String _shortRp(int value) {
  if (value >= 1000000) {
    final jt = value / 1000000;
    return 'Rp ${jt.toStringAsFixed(jt % 1 == 0 ? 0 : 1)}jt';
  }
  if (value >= 1000) return 'Rp ${(value / 1000).round()}rb';
  return formatRupiah(value);
}
