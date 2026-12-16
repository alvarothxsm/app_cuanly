import 'package:material_ui/material_ui.dart';

/// Adaptive Cuanly color palette stored on [ThemeData.extensions].
///
/// Widgets read the active palette from the current theme with
/// `context.appColors`, so colors follow light/dark mode without any mutable
/// global state.
@immutable
class CuanlyPalette extends ThemeExtension<CuanlyPalette> {
  const CuanlyPalette({
    required this.isDark,
    required this.blue50,
    required this.blue100,
    required this.blue200,
    required this.blue300,
    required this.blue500,
    required this.blue600,
    required this.blue700,
    required this.blue900,
    required this.primary,
    required this.cyan,
    required this.teal,
    required this.tealDark,
    required this.navy,
    required this.textPrimary,
    required this.textSecondary,
    required this.background,
    required this.surface,
    required this.softSurface,
    required this.surfaceMuted,
    required this.border,
    required this.shadow,
    required this.introDotInactive,
    required this.navActiveTint,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
  });

  final bool isDark;
  final Color blue50;
  final Color blue100;
  final Color blue200;
  final Color blue300;
  final Color blue500;
  final Color blue600;
  final Color blue700;
  final Color blue900;
  final Color primary;
  final Color cyan;
  final Color teal;
  final Color tealDark;
  final Color navy;
  final Color textPrimary;
  final Color textSecondary;
  final Color background;
  final Color surface;
  final Color softSurface;
  final Color surfaceMuted;
  final Color border;
  final Color shadow;
  final Color introDotInactive;
  final Color navActiveTint;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color surfaceContainerLowest;
  final Color surfaceContainerLow;
  final Color surfaceContainer;
  final Color surfaceContainerHigh;
  final Color surfaceContainerHighest;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;

  static const light = CuanlyPalette(
    isDark: false,
    blue50: Color(0xFFF3F8FC),
    blue100: Color(0xFFE2EFF9),
    blue200: Color(0xFFBEDDF4),
    blue300: Color(0xFF86C0EA),
    blue500: Color(0xFF107AC6),
    blue600: Color(0xFF005B9C),
    blue700: Color(0xFF00477A),
    blue900: Color(0xFF052339),
    primary: Color(0xFF005B9C),
    cyan: Color(0xFF107AC6),
    teal: Color(0xFF107AC6),
    tealDark: Color(0xFF107AC6),
    navy: Color(0xFF052339),
    textPrimary: Color(0xFF052339),
    textSecondary: Color(0xFF107AC6),
    background: Color(0xFFF3F8FC),
    surface: Color(0xFFFFFFFF),
    softSurface: Color(0xFFE2EFF9),
    surfaceMuted: Color(0xFFE2EFF9),
    border: Color(0xFFBEDDF4),
    shadow: Color(0x14005B9C),
    introDotInactive: Color(0xFFBEDDF4),
    navActiveTint: Color(0xFFE2EFF9),
    success: Color(0xFF005B9C),
    successSoft: Color(0xFFE2EFF9),
    warning: Color(0xFF107AC6),
    warningSoft: Color(0xFFE2EFF9),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF8FBFE),
    surfaceContainer: Color(0xFFFFFFFF),
    surfaceContainerHigh: Color(0xFFEAF4FC),
    surfaceContainerHighest: Color(0xFFE2EFF9),
    error: Color(0xFFD92D20),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFEE4E2),
    onErrorContainer: Color(0xFF7A271A),
  );

  static const dark = CuanlyPalette(
    isDark: true,
    blue50: Color(0xFF07131D),
    blue100: Color(0xFF142736),
    blue200: Color(0xFF25445C),
    blue300: Color(0xFF6489A6),
    blue500: Color(0xFF4BA9E0),
    blue600: Color(0xFF2286C7),
    blue700: Color(0xFFA9D6F2),
    blue900: Color(0xFFF2F8FD),
    primary: Color(0xFF2286C7),
    cyan: Color(0xFF4BA9E0),
    teal: Color(0xFF4BA9E0),
    tealDark: Color(0xFF4BA9E0),
    navy: Color(0xFFF2F8FD),
    textPrimary: Color(0xFFF2F8FD),
    textSecondary: Color(0xFF8FB6D1),
    background: Color(0xFF07131D),
    surface: Color(0xFF0F202C),
    softSurface: Color(0xFF142736),
    surfaceMuted: Color(0xFF142736),
    border: Color(0xFF25445C),
    shadow: Color(0x99000000),
    introDotInactive: Color(0xFF25445C),
    navActiveTint: Color(0xFF142736),
    success: Color(0xFF2286C7),
    successSoft: Color(0xFF142736),
    warning: Color(0xFF4BA9E0),
    warningSoft: Color(0xFF142736),
    surfaceContainerLowest: Color(0xFF07131D),
    surfaceContainerLow: Color(0xFF0C1B27),
    surfaceContainer: Color(0xFF0F202C),
    surfaceContainerHigh: Color(0xFF142736),
    surfaceContainerHighest: Color(0xFF1A3348),
    error: Color(0xFFD92D20),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFF3B1512),
    onErrorContainer: Color(0xFFFFDAD5),
  );

  static CuanlyPalette of(BuildContext context) {
    final theme = Theme.of(context);
    return theme.extension<CuanlyPalette>() ??
        (theme.brightness == Brightness.dark ? dark : light);
  }

  @override
  CuanlyPalette copyWith({
    bool? isDark,
    Color? blue50,
    Color? blue100,
    Color? blue200,
    Color? blue300,
    Color? blue500,
    Color? blue600,
    Color? blue700,
    Color? blue900,
    Color? primary,
    Color? cyan,
    Color? teal,
    Color? tealDark,
    Color? navy,
    Color? textPrimary,
    Color? textSecondary,
    Color? background,
    Color? surface,
    Color? softSurface,
    Color? surfaceMuted,
    Color? border,
    Color? shadow,
    Color? introDotInactive,
    Color? navActiveTint,
    Color? success,
    Color? successSoft,
    Color? warning,
    Color? warningSoft,
    Color? surfaceContainerLowest,
    Color? surfaceContainerLow,
    Color? surfaceContainer,
    Color? surfaceContainerHigh,
    Color? surfaceContainerHighest,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
  }) {
    return CuanlyPalette(
      isDark: isDark ?? this.isDark,
      blue50: blue50 ?? this.blue50,
      blue100: blue100 ?? this.blue100,
      blue200: blue200 ?? this.blue200,
      blue300: blue300 ?? this.blue300,
      blue500: blue500 ?? this.blue500,
      blue600: blue600 ?? this.blue600,
      blue700: blue700 ?? this.blue700,
      blue900: blue900 ?? this.blue900,
      primary: primary ?? this.primary,
      cyan: cyan ?? this.cyan,
      teal: teal ?? this.teal,
      tealDark: tealDark ?? this.tealDark,
      navy: navy ?? this.navy,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      softSurface: softSurface ?? this.softSurface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      introDotInactive: introDotInactive ?? this.introDotInactive,
      navActiveTint: navActiveTint ?? this.navActiveTint,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      surfaceContainerLowest:
          surfaceContainerLowest ?? this.surfaceContainerLowest,
      surfaceContainerLow: surfaceContainerLow ?? this.surfaceContainerLow,
      surfaceContainer: surfaceContainer ?? this.surfaceContainer,
      surfaceContainerHigh: surfaceContainerHigh ?? this.surfaceContainerHigh,
      surfaceContainerHighest:
          surfaceContainerHighest ?? this.surfaceContainerHighest,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
    );
  }

  @override
  CuanlyPalette lerp(covariant CuanlyPalette? other, double t) {
    if (other == null) return this;
    return t < 0.5 ? this : other;
  }
}

extension CuanlyPaletteContext on BuildContext {
  CuanlyPalette get appColors => CuanlyPalette.of(this);
}

/// Fixed Cuanly brand colors plus light palette constants kept for tests and
/// static brand uses. Widgets should use `context.appColors` for adaptive
/// colors.
class AppColors {
  AppColors._();

  // Fixed colors (same in both themes)
  static const white = Color(0xFFFFFFFF);
  static const transparent = Color(0x00000000);
  static const danger = Color(0xFFD92D20);

  // Fixed brand scale for gradients, badges, and filled accents.
  static const brandBlue500 = Color(0xFF107AC6);
  static const brandBlue600 = Color(0xFF005B9C);
  static const brandBlue700 = Color(0xFF00477A);
  static const brandBlue900 = Color(0xFF052339);

  // Splash & onboarding fixed brand colors
  static const introBlue = brandBlue600;
  static const introNavy = brandBlue700;
  static const introCyan = brandBlue500;
  static const navBadge = brandBlue600;

  // Light palette constants (static fallbacks and legacy test references).
  static const blue50 = Color(0xFFF3F8FC);
  static const blue100 = Color(0xFFE2EFF9);
  static const blue200 = Color(0xFFBEDDF4);
  static const blue300 = Color(0xFF86C0EA);
  static const blue500 = Color(0xFF107AC6);
  static const blue600 = Color(0xFF005B9C);
  static const blue700 = Color(0xFF00477A);
  static const blue900 = Color(0xFF052339);
  static const primary = blue600;
  static const cyan = blue500;
  static const teal = blue500;
  static const tealDark = blue500;
  static const navy = blue900;
  static const textPrimary = blue900;
  static const textSecondary = blue500;
  static const background = blue50;
  static const surface = white;
  static const softSurface = blue100;
  static const surfaceMuted = blue100;
  static const border = blue200;
  static const shadow = Color(0x14005B9C);
  static const introDotInactive = blue200;
  static const navActiveTint = blue100;
  static const success = blue600;
  static const successSoft = blue100;
  static const warning = blue500;
  static const warningSoft = blue100;
}
