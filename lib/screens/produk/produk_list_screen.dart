import 'package:material_ui/material_ui.dart';

import '../../core/app_colors.dart';
import '../../core/app_data_refresh.dart';
import '../../services/product_service.dart';
import '../../services/sale_service.dart';
import '../../widgets/app_button.dart';
import '../../widgets/floating_bottom_nav.dart';
import '../../widgets/ui_helpers.dart';
import '../pengeluaran/record_expense_screen.dart';
import 'add_product_screen.dart';
import 'dp_payment_screen.dart';
import 'widgets/product_card.dart';

/// Requests a product-status filter from another tab. Unlike [ValueNotifier],
/// [select] always notifies, so re-requesting the same filter still applies it
/// even when the Produk tab is already open.
class ProductFilterNotifier extends ChangeNotifier {
  int _filter = 0;

  int get filter => _filter;

  void select(int filter) {
    _filter = filter;
    notifyListeners();
  }
}

typedef _Entry = ({Product product, int? soldUnits, bool partial});

class ProdukListScreen extends StatefulWidget {
  const ProdukListScreen({super.key, this.filterNotifier});

  final ProductFilterNotifier? filterNotifier;

  @override
  State<ProdukListScreen> createState() => _ProdukListScreenState();
}

class _ProdukListScreenState extends State<ProdukListScreen> {
  final _search = TextEditingController();
  final _service = const ProductService();
  final _saleService = const SaleService();
  int _filter = 0;
  String _query = '';
  late Future<List<Product>> _future;
  Map<String, int> _soldUnits = const {};

  @override
  void initState() {
    super.initState();
    _filter = widget.filterNotifier?.filter ?? 0;
    widget.filterNotifier?.addListener(_handleFilterRequest);
    _future = _load();
  }

  Future<List<Product>> _load({bool forceRefresh = false}) async {
    final products = await _service.fetchProducts(forceRefresh: forceRefresh);
    _soldUnits = await _service.fetchSoldUnits(products);
    return products;
  }

  @override
  void dispose() {
    widget.filterNotifier?.removeListener(_handleFilterRequest);
    _search.dispose();
    super.dispose();
  }

  void _handleFilterRequest() {
    final requested = widget.filterNotifier?.filter;
    if (!mounted || requested == null || requested == _filter) return;
    setState(() => _filter = requested);
  }

  // Badan blok, bukan "=>": callback setState tidak boleh mengembalikan Future.
  void _reload() {
    setState(() {
      _future = _load(forceRefresh: true);
    });
  }

  Future<void> _openAddProduct() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const AddProductScreen()),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _openRecordExpense() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const RecordExpenseScreen()),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _openEditProduct(Product product) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AddProductScreen(product: product),
      ),
    );
    if (saved == true && mounted) _reload();
  }

  Future<bool> _showConfirmDialog({
    required IconData icon,
    required String title,
    required String message,
    Color? accentColor,
  }) async {
    final resolvedAccent = accentColor ?? context.appColors.blue600;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: context.appColors.surface,
          surfaceTintColor: AppColors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          icon: Icon(icon, color: resolvedAccent, size: 30),
          title: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.appColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.appColors.blue500,
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: resolvedAccent,
                foregroundColor: AppColors.white,
                elevation: 0,
                minimumSize: const Size(104, 44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: const Text(
                'Setujui',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );
      },
    );
    return confirmed == true;
  }

  Future<void> _confirmDelete(Product product) async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.delete_outline_rounded,
      title: 'Hapus produk',
      message:
          'Yakin ingin menghapus "${product.name}"? Produk yang dihapus tidak dapat dikembalikan.',
      accentColor: AppColors.danger,
    );
    if (!confirmed || !mounted) return;

    try {
      await _service.deleteProduct(product.id);
      if (!mounted) return;
      AppDataRefresh.notifyChanged();
      _showSnack('Produk berhasil dihapus');
      _reload();
    } catch (error) {
      if (!mounted) return;
      _showSnack(_errorMessage(error, 'Gagal menghapus produk. Coba lagi.'));
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  String _errorMessage(Object error, String fallback) {
    if (error is SaleSaveException) return error.message;
    if (error is ProductSaveException) return error.message;
    return fallback;
  }

  Future<void> _markSold(Product product) async {
    final confirmed = await _showConfirmDialog(
      icon: Icons.sell_outlined,
      title: 'Konfirmasi penjualan',
      message:
          'Yakin ingin menandai "${product.name}" sebagai terjual? Stok akan dikurangi dan penjualan dicatat.',
    );
    if (!confirmed || !mounted) return;

    try {
      await _saleService.recordSale(product);
      if (!mounted) return;
      AppDataRefresh.notifyChanged();
      final remainingStock = product.stock > 0 ? product.stock - 1 : 0;
      _showSnack(
        remainingStock == 0
            ? '${product.name} berhasil ditandai terjual'
            : '${product.name} berhasil ditandai terjual · Stok tersisa $remainingStock',
      );
      _reload();
    } catch (error) {
      if (!mounted) return;
      _showSnack(_errorMessage(error, 'Gagal mencatat penjualan. Coba lagi.'));
    }
  }

  Future<void> _recordDp(Product product) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            DpPaymentScreen(product: product, type: DpPaymentType.downPayment),
      ),
    );
    if (saved == true && mounted) _reload();
  }

  Future<void> _payDp(Product product) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) =>
            DpPaymentScreen(product: product, type: DpPaymentType.settlement),
      ),
    );
    if (saved == true && mounted) _reload();
  }

  /// Produk yang baru terjual sebagian mendapat kartu stok dan kartu terjual.
  List<_Entry> _entries(List<Product> products) => [
    for (final p in products) ...[
      if (p.status == ProductStatus.sold)
        (product: p, soldUnits: _soldUnits[p.id] ?? 0, partial: false)
      else ...[
        (product: p, soldUnits: null, partial: false),
        if ((_soldUnits[p.id] ?? 0) > 0)
          (
            product: p.copyWith(status: ProductStatus.sold),
            soldUnits: _soldUnits[p.id],
            partial: true,
          ),
      ],
    ],
  ];

  List<_Entry> _applyFilter(List<_Entry> entries) => entries.where((entry) {
    final p = entry.product;
    final matchFilter = switch (_filter) {
      1 => p.status == ProductStatus.available,
      2 => p.status == ProductStatus.dp,
      3 => p.status == ProductStatus.sold,
      _ => true,
    };
    final q = _query.trim().toLowerCase();
    final matchQuery =
        q.isEmpty ||
        p.name.toLowerCase().contains(q) ||
        p.variant.toLowerCase().contains(q) ||
        p.customerName.toLowerCase().contains(q) ||
        p.customerPhone.toLowerCase().contains(q);
    return matchFilter && matchQuery;
  }).toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.appColors.background,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 18),
              _buildSearch(),
              const SizedBox(height: 12),
              _buildActions(),
              const SizedBox(height: 16),
              _buildFilters(),
              const SizedBox(height: 14),
              Expanded(
                child: FutureBuilder<List<Product>>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const ListSkeleton(count: 4);
                    }
                    if (snap.hasError) {
                      return _ErrorState(
                        detail: snap.error?.toString(),
                        onRetry: _reload,
                      );
                    }
                    final items = _applyFilter(_entries(snap.data ?? const []));
                    if (items.isEmpty) {
                      return const EmptyStateCard(
                        icon: Icons.inventory_2_outlined,
                        title: 'Produk tidak ditemukan',
                        subtitle:
                            'Coba kata kunci lain atau ubah filter status.',
                      );
                    }
                    return RefreshIndicator(
                      color: context.appColors.primary,
                      onRefresh: () async => _reload(),
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.only(
                          bottom:
                              kFloatingNavClearance +
                              MediaQuery.paddingOf(context).bottom,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (_, i) {
                          final (:product, :soldUnits, :partial) = items[i];
                          return ProductCard(
                            item: product,
                            soldUnits: soldUnits,
                            // Menu hanya ada di kartu utama produk.
                            onEdit: partial
                                ? null
                                : () => _openEditProduct(product),
                            onDelete: partial
                                ? null
                                : () => _confirmDelete(product),
                            onMarkSold: () => _markSold(product),
                            onRecordDp: () => _recordDp(product),
                            onPayDp: () => _payDp(product),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Produk',
                style: TextStyle(
                  color: context.appColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Kelola stok dan status produk',
                style: TextStyle(
                  color: context.appColors.blue500,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: context.appColors.surface,
            borderRadius: BorderRadius.all(Radius.circular(16)),
            boxShadow: [
              BoxShadow(
                color: context.appColors.shadow,
                blurRadius: 24,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Icon(
            Icons.tune_rounded,
            color: context.appColors.blue700,
            size: 20,
          ),
        ),
      ],
    );
  }

  Widget _buildSearch() {
    return Container(
      decoration: BoxDecoration(
        color: context.appColors.surface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: context.appColors.shadow,
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: TextField(
        controller: _search,
        onChanged: (v) => setState(() => _query = v),
        style: TextStyle(color: context.appColors.textPrimary, fontSize: 14),
        decoration: InputDecoration(
          filled: true,
          fillColor: context.appColors.surface,
          hintText: 'Cari hoodie, sepatu, jaket...',
          hintStyle: TextStyle(color: context.appColors.blue300, fontSize: 14),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: context.appColors.blue500,
            size: 20,
          ),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
                  onPressed: () {
                    _search.clear();
                    setState(() => _query = '');
                  },
                  icon: Icon(
                    Icons.close_rounded,
                    color: context.appColors.blue500,
                    size: 18,
                  ),
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(
              color: context.appColors.blue200,
              width: 1.2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActions() {
    return Row(
      children: [
        Expanded(
          child: AppButton(
            label: 'Tambah produk',
            icon: Icons.add_rounded,
            height: 52,
            onPressed: _openAddProduct,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AppButton(
            label: 'Catat pengeluaran',
            icon: Icons.payments_outlined,
            outlined: true,
            height: 52,
            onPressed: _openRecordExpense,
          ),
        ),
      ],
    );
  }

  Widget _buildFilters() {
    const filters = ['Semua', 'Tersedia', 'DP', 'Terjual'];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final selected = _filter == i;
          return GestureDetector(
            onTap: () => setState(() => _filter = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: selected ? null : context.appColors.surface,
                gradient: selected
                    ? LinearGradient(
                        colors: [
                          AppColors.brandBlue600,
                          AppColors.brandBlue500,
                        ],
                      )
                    : null,
                borderRadius: BorderRadius.circular(999),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: context.appColors.blue600.withValues(
                            alpha: 0.18,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: context.appColors.shadow,
                          blurRadius: 18,
                          offset: Offset(0, 6),
                        ),
                      ],
              ),
              child: Center(
                child: Text(
                  filters[i],
                  style: TextStyle(
                    color: selected
                        ? AppColors.white
                        : context.appColors.blue700,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  final String? detail;
  const _ErrorState({required this.onRetry, this.detail});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AppCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_rounded,
              color: context.appColors.textSecondary,
              size: 32,
            ),
            const SizedBox(height: 10),
            Text(
              'Gagal memuat produk',
              style: TextStyle(
                color: context.appColors.textPrimary,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              (detail ?? '').trim().isEmpty
                  ? 'Periksa koneksi lalu coba lagi.'
                  : detail!.trim(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.appColors.textSecondary,
                fontSize: 12,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}
