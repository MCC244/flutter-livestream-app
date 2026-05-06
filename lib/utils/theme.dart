import 'package:flutter/material.dart';

/// ─── App Colors ───────────────────────────────────────────────────
class AppColors {
  static const primary = Color(0xFF7C3AED); // Violet
  static const primaryLight = Color(0xFF9D5FF3);
  static const secondary = Color(0xFFEC4899); // Pink
  static const accent = Color(0xFF06B6D4); // Cyan
  static const success = Color(0xFF10B981);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);

  // Dark mode
  static const darkBg = Color(0xFF0A0A0F);
  static const darkSurface = Color(0xFF12121A);
  static const darkCard = Color(0xFF1A1A26);
  static const darkBorder = Color(0xFF2D2D3D);

  // Light mode
  static const lightBg = Color(0xFFF8F7FF);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightCard = Color(0xFFF0EEF9);
  static const lightBorder = Color(0xFFE0DBFF);

  // Glass effects
  static const glassLight = Color(0x1AFFFFFF);
  static const glassMedium = Color(0x30FFFFFF);
  static const glassDark = Color(0x0A000000);

  static Color getBackground(bool isDark) => isDark ? darkBg : lightBg;
  static Color getSurface(bool isDark) => isDark ? darkSurface : lightSurface;
  static Color getCard(bool isDark) => isDark ? darkCard : lightCard;
  static Color getBorder(bool isDark) => isDark ? darkBorder : lightBorder;
  static Color getGlassMedium(bool isDark) =>
      isDark ? const Color(0x25FFFFFF) : const Color(0x80FFFFFF);
  static Color getGlassBorder(bool isDark) =>
      isDark ? const Color(0x25FFFFFF) : const Color(0x60FFFFFF);
  static Color getTextPrimary(bool isDark) =>
      isDark ? const Color(0xFFFFFFFF) : const Color(0xFF1A1A2E);
  static Color getTextSecondary(bool isDark) =>
      isDark ? const Color(0xFFB0B0CC) : const Color(0xFF6B6B8A);
  static Color getTextTertiary(bool isDark) =>
      isDark ? const Color(0xFF606078) : const Color(0xFFA0A0BC);

  static const Color darkBackground = Color(0xFF0A0A0F);
  static const Color glassBorder = Color(0x25FFFFFF);
  static const Color info = Color(0xFF06B6D4);
  static const Color primaryDark = Color(0xFF5B21B6);
}

/// ─── Spacing ──────────────────────────────────────────────────────
class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

/// ─── Radius ───────────────────────────────────────────────────────
class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 28;
  static const double full = 999;
}

/// ─── Gradients ────────────────────────────────────────────────────
class AppGradients {
  static const primaryGradient = LinearGradient(
    colors: [AppColors.primary, AppColors.secondary],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const liveGradient = LinearGradient(
    colors: [Color(0xFFEF4444), Color(0xFFEC4899)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const darkOverlay = LinearGradient(
    colors: [Colors.transparent, Color(0xCC000000)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

/// ─── Typography ───────────────────────────────────────────────────
class AppTypography {
  static TextStyle heading1(Color color) => TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w800,
    color: color,
    letterSpacing: -0.5,
  );
  static TextStyle heading2(Color color) => TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: color,
    letterSpacing: -0.3,
  );
  static TextStyle heading3(Color color) =>
      TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: color);
  static TextStyle body(Color color) => TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: color,
    height: 1.5,
  );
  static TextStyle bodySmall(Color color) => TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: color,
    height: 1.4,
  );
  static TextStyle caption(Color color) => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    color: color,
    letterSpacing: 0.3,
  );
  static TextStyle label(Color color) => TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: color,
    letterSpacing: 0.5,
  );
}

/// ─── Themes ───────────────────────────────────────────────────────
// AppTheme moved to top-level functions
ThemeData darkTheme() => ThemeData(
  brightness: Brightness.dark,
  primaryColor: AppColors.primary,
  scaffoldBackgroundColor: AppColors.darkBg,
  colorScheme: const ColorScheme.dark(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    surface: AppColors.darkSurface,
    error: AppColors.error,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.darkCard,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.darkBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.darkBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
    ),
  ),
);

ThemeData lightTheme() => ThemeData(
  brightness: Brightness.light,
  primaryColor: AppColors.primary,
  scaffoldBackgroundColor: AppColors.lightBg,
  colorScheme: const ColorScheme.light(
    primary: AppColors.primary,
    secondary: AppColors.secondary,
    surface: AppColors.lightSurface,
    error: AppColors.error,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: AppColors.lightCard,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.lightBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.lightBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      borderSide: const BorderSide(color: AppColors.primary, width: 2),
    ),
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
    ),
  ),
);
