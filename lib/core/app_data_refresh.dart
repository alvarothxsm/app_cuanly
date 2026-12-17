import 'package:material_ui/material_ui.dart';
class AppDataRefresh {
  AppDataRefresh._();
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);
  static void notifyChanged() => revision.value++;
}
