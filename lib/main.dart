import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/app_prefs.dart';
import 'core/supabase_client.dart';
import 'core/theme_controller.dart';

/// Fresh-testing escape hatch:
/// `flutter run --dart-define=RESET_ONBOARDING=true`
const _resetOnboardingOnLaunch = bool.fromEnvironment('RESET_ONBOARDING');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_resetOnboardingOnLaunch) {
    await AppPrefs.resetOnboarding();
    debugPrint('Onboarding completion reset for this launch.');
  }

  await ThemeController.load();

  if (hasSupabaseConfig) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabasePublishableKey,
    );
  } else {
    debugPrint(
      'Supabase not configured. Running with demo data. '
      'Provide --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...',
    );
  }

  runApp(const CuanlyApp());
}
