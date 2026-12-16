import 'package:material_ui/material_ui.dart';

/// Cuanly fintech palette.
///
/// A single-hue blue scale provides depth through tonal layering. Red is
/// reserved exclusively for errors and negative outcomes.
class AppColors {
  AppColors._();

  // Blue scale
  static const blue50 = Color(0xFFF3F8FC);
  static const blue100 = Color(0xFFE2EFF9);
  static const blue200 = Color(0xFFBEDDF4);
  static const blue300 = Color(0xFF86C0EA);
  static const blue500 = Color(0xFF107AC6);
  static const blue600 = Color(0xFF005B9C);
  static const blue700 = Color(0xFF00477A);
  static const blue900 = Color(0xFF052339);

  static const white = Color(0xFFFFFFFF);
  static const transparent = Color(0x00000000);
  static const danger = Color(0xFFD92D20);

  // Core aliases
  static const primary = blue600;
  static const cyan = blue500;
  static const teal = blue500;
  static const tealDark = blue500;
  static const navy = blue900;
  static const textPrimary = blue900;
  static const textSecondary = blue500;

  // Surfaces
  static const background = blue50;
  static const surface = white;
  static const softSurface = blue100;
  static const surfaceMuted = blue100;
  static const border = blue200;
  static const shadow = Color(0x14005B9C); // blue600 at 8%

  // Splash & onboarding
  static const introBlue = blue600;
  static const introNavy = blue700;
  static const introCyan = blue500;
  static const introDotInactive = blue200;

  // Floating bottom navigation
  static const navActiveTint = blue100;
  static const navBadge = blue600;

  // Semantic aliases stay inside the blue scale
  static const success = blue600;
  static const successSoft = blue100;
  static const warning = blue500;
  static const warningSoft = blue100;
}
