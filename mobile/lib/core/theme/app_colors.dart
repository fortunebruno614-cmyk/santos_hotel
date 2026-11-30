import 'package:material_ui/material_ui.dart';

/// Santo Hotel brand palette, derived from the website's OKLCH design tokens:
/// deep forest primary, warm ivory surfaces and a restrained gold accent.
class AppColors {
  const AppColors._();

  static const forest = Color(0xFF173D2F);
  static const forestDeep = Color(0xFF0D291F);
  static const forestLight = Color(0xFF2C5A47);
  static const gold = Color(0xFFC1934A);
  static const goldSoft = Color(0xFFE8D5B0);
  static const cream = Color(0xFFFBFAF6);
  static const sand = Color(0xFFF3EFE5);
  static const ink = Color(0xFF1F2A25);
  static const muted = Color(0xFF6E7A73);
  static const line = Color(0xFFE3E4DB);

  static const darkBackground = Color(0xFF0B1310);
  static const darkSurface = Color(0xFF121D18);
  static const darkCard = Color(0xFF18251F);
  static const darkLine = Color(0xFF2A3A32);
  static const darkInk = Color(0xFFF1F4EE);
  static const darkMuted = Color(0xFFA7B3AB);
  static const mint = Color(0xFF9DCDB4);
  static const danger = Color(0xFFB3261E);
  static const success = Color(0xFF2E7D5B);
  static const warning = Color(0xFFB7791F);
  static const info = Color(0xFF2F6690);
}

class AppGradients {
  const AppGradients._();

  static const hero = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x1A000000), Color(0xB3000000)],
  );

  static const forest = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [AppColors.forest, AppColors.forestDeep],
  );
}
