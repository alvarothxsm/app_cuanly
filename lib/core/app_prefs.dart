import 'package:shared_preferences/shared_preferences.dart';

/// Small app-level flags persisted on the device.
class AppPrefs {
  AppPrefs._();

  /// Bump this whenever onboarding content changes and should be shown again.
  ///
  /// Storing a *version* (instead of a plain boolean) means older/stale flags
  /// can never permanently hide the flow. Version 2 intentionally invalidates
  /// the legacy `cuanly_onboarding_completed_v1 = true` value that previously
  /// made the app jump straight from Splash to Login.
  static const int onboardingVersion = 2;

  static const String onboardingVersionKey = 'cuanly_onboarding_version';

  /// Legacy boolean key from earlier builds. It is ignored on read and removed
  /// as soon as onboarding is completed or reset.
  static const String legacyOnboardingCompletedKey =
      'cuanly_onboarding_completed_v1';

  /// True only when this build's onboarding version (or newer) was completed.
  static Future<bool> hasCompletedOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final completedVersion = prefs.getInt(onboardingVersionKey) ?? 0;
      return completedVersion >= onboardingVersion;
    } catch (_) {
      // If storage is unavailable, prefer showing onboarding to skipping it.
      return false;
    }
  }

  static Future<void> markOnboardingCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(onboardingVersionKey, onboardingVersion);
      // Clean up the old flag so it can never confuse future releases.
      await prefs.remove(legacyOnboardingCompletedKey);
    } catch (_) {
      // Ignore storage failures: onboarding is a convenience, not auth state.
    }
  }

  /// Forces onboarding to appear again on the next launch.
  ///
  /// Useful for fresh testing and for a future "show intro again" setting.
  static Future<void> resetOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(onboardingVersionKey);
      await prefs.remove(legacyOnboardingCompletedKey);
    } catch (_) {
      // Ignore storage failures.
    }
  }
}
