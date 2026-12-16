import 'package:material_ui/material_ui.dart';

/// App-wide signal that product/transaction data changed.
///
/// Tabs kept alive by the main shell listen to this so their cached summaries
/// reload after a product or expense is saved.
class AppDataRefresh {
  AppDataRefresh._();

  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static void notifyChanged() => revision.value++;
}
