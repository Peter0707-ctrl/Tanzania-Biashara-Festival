import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TbfColors {
  static const Color primary = Color(0xFF0B6B68);
  static const Color primaryDark = Color(0xFF054543);
  static const Color primaryLight = Color(0xFF14918D);
  static const Color mintTint = Color(0xFFE7F4F3);
  static const Color mintDot = Color(0xFF4ADE80);
  static const Color background = Color(0xFFF4F6F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color inputFill = Color(0xFFF5F7F7);
  static const Color border = Color(0xFFE6ECEA);
  static const Color ink = Color(0xFF0B1514);
  static const Color inkSoft = Color(0xFF334155);
  static const Color muted = Color(0xFF6B7B79);
  static const Color success = Color(0xFF059669);
  static const Color successBg = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF0B1514).withValues(alpha: 0.05),
          blurRadius: 22,
          spreadRadius: -2,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get softShadow => [
        BoxShadow(
          color: const Color(0xFF0B1514).withValues(alpha: 0.035),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ];
}

class TbfTheme {
  static TextStyle headingStyle({
    double size = 20,
    FontWeight weight = FontWeight.w700,
    Color color = TbfColors.ink,
    double? height,
  }) {
    return GoogleFonts.inter(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: size >= 20 ? -0.45 : -0.2,
    );
  }

  static TextStyle bodyStyle({
    double size = 14,
    FontWeight weight = FontWeight.w500,
    Color color = TbfColors.ink,
    double? height,
  }) {
    return GoogleFonts.fredoka(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: TbfColors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: TbfColors.primary,
        primary: TbfColors.primary,
        secondary: TbfColors.mintDot,
        surface: TbfColors.surface,
      ),
    );
    return base.copyWith(
      textTheme: base.textTheme.copyWith(
        headlineLarge: headingStyle(size: 28),
        headlineMedium: headingStyle(size: 22),
        headlineSmall: headingStyle(size: 18),
        titleLarge: headingStyle(size: 17, weight: FontWeight.w600),
        titleMedium: bodyStyle(size: 15, weight: FontWeight.w600),
        bodyLarge: bodyStyle(size: 15, weight: FontWeight.w500),
        bodyMedium: bodyStyle(size: 14, weight: FontWeight.w500),
        bodySmall: bodyStyle(size: 12, color: TbfColors.muted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: TbfColors.surface,
        foregroundColor: TbfColors.ink,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: headingStyle(size: 18),
      ),
      cardTheme: CardThemeData(
        color: TbfColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: TbfColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: headingStyle(
            size: 15.5,
            weight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: TbfColors.primary,
          side: BorderSide(color: TbfColors.primary.withValues(alpha: 0.28), width: 1.2),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          textStyle: bodyStyle(
            size: 13.5,
            weight: FontWeight.w700,
            color: TbfColors.primary,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TbfColors.inputFill,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: TbfColors.primary, width: 1.5),
        ),
        labelStyle: bodyStyle(size: 13, color: TbfColors.muted),
        hintStyle: bodyStyle(size: 13, color: TbfColors.muted),
        prefixIconColor: TbfColors.muted,
      ),
    );
  }
}
