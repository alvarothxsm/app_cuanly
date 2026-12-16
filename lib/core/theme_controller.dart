import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists and exposes the selected light/dark mode.
class ThemeController {
  ThemeController._();

  static const _darkModeKey = 'cuanly_dark_mode';

  static final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  static bool get isDark => mode.value == ThemeMode.dark;

  static ThemeMode _modeFor(bool dark) =>
      dark ? ThemeMode.dark : ThemeMode.light;

  static Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      mode.value = _modeFor(prefs.getBool(_darkModeKey) ?? false);
    } catch (_) {
      mode.value = ThemeMode.light;
    }
  }

  static Future<void> setDark(bool dark) async {
    mode.value = _modeFor(dark);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_darkModeKey, dark);
    } catch (_) {
      // A storage failure should not stop the theme from switching.
    }
  }
}
