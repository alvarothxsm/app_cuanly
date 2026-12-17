import 'product_service.dart';

/// Products that need attention: low stock and unpaid DP.
class StoreNotifications {
  final List<Product> lowStock;
  final List<Product> unpaidDp;

  const StoreNotifications({
    required this.lowStock,
    required this.unpaidDp,
  });

  bool get isEmpty => lowStock.isEmpty && unpaidDp.isEmpty;
  bool get isNotEmpty => !isEmpty;
}

class NotificationService {
  const NotificationService();

  /// Available products at or below this stock count are "menipis".
  static const lowStockThreshold = 2;

  Future<StoreNotifications> fetch({bool forceRefresh = false}) async {
    final products = await const ProductService().fetchProducts(
      forceRefresh: forceRefresh,
    );
    final lowStock = products
        .where(
          (p) =>
              p.status == ProductStatus.available &&
              p.stock <= lowStockThreshold,
        )
        .toList();
    final unpaidDp = products
        .where((p) => p.status == ProductStatus.dp)
        .toList();
    return StoreNotifications(lowStock: lowStock, unpaidDp: unpaidDp);
  }
}
