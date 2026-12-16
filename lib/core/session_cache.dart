import '../services/product_service.dart';
import '../services/report_service.dart';

/// Single place to drop per-account data kept in memory.
///
/// Logging out (or switching accounts) calls this so the next account can never
/// see the previous account's products, dashboard, or transaction reports.
class SessionCache {
  SessionCache._();

  static void clear() {
    ProductService.clearCache();
    ReportService.clearCache();
  }
}
