import 'package:supabase_flutter/supabase_flutter.dart';

/// Compile-time config. Defaults below come from the local, gitignored
/// `dart_defines.json` so a plain `flutter run` works with no extra flags.
/// `--dart-define` values still override the defaults when provided.
const supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://jqczkrrxghllindlkqjc.supabase.co',
);
const supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: String.fromEnvironment(
    'SUPABASE_ANON_KEY', // back-compat
    defaultValue: 'sb_publishable_FbnAsTos8LHBBq0f9wUF5g_4_sp6laz',
  ),
);

/// Whether compile-time Supabase credentials were provided.
bool get hasSupabaseConfig =>
    supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

/// Whether Supabase has actually been initialized. Screens and widget tests
/// that do not run `main()` fall back to demo data instead of calling
/// `Supabase.instance` before `Supabase.initialize`.
bool get isSupabaseConfigured {
  if (!hasSupabaseConfig) return false;
  try {
    return Supabase.instance.isInitialized;
  } catch (_) {
    return false;
  }
}

SupabaseClient get supabase => Supabase.instance.client;
