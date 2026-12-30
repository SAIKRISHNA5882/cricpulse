import 'package:flutter/material.dart';

class CricColors {
  const CricColors._();

  // Vibrant Indian Cricket Stadium Palette (Daylight-first!)
  static const Color pitchGreen = Color(0xFF16A34A);
  static const Color pitchGreenDark = Color(0xFF15803D);
  static const Color royalBlue = Color(0xFF1D4ED8);
  static const Color royalBlueDark = Color(0xFF1E3A8A);
  static const Color electricSky = Color(0xFF0284C7);
  static const Color saffron = Color(0xFFEA580C);
  static const Color amberBoundary = Color(0xFFF59E0B);
  static const Color wicketRed = Color(0xFFDC2626);
  static const Color freeHitViolet = Color(0xFF7C3AED);
  static const Color extraCyan = Color(0xFF0891B2);
  static const Color orangeCap = Color(0xFFEA580C);
  static const Color purpleCap = Color(0xFF7C3AED);

  // Clean Crisp Daylight Surfaces (Default!)
  static const Color lightBg = Color(0xFFF4F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFDBE4F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  // Night Match Dark Surfaces (Optional Toggle)
  static const Color darkBg = Color(0xFF0B132B);
  static const Color darkSurface = Color(0xFF131D3A);
  static const Color darkCard = Color(0xFF182447);
  static const Color darkCardElevated = Color(0xFF223059);
  static const Color darkBorder = Color(0xFF334473);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFFA5B4CE);
}

class AppTheme {
  const AppTheme._();

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: CricColors.royalBlue,
      onPrimary: Colors.white,
      secondary: CricColors.pitchGreen,
      onSecondary: Colors.white,
      tertiary: CricColors.saffron,
      onTertiary: Colors.white,
      error: CricColors.wicketRed,
      onError: Colors.white,
      surface: CricColors.lightSurface,
      onSurface: CricColors.lightTextPrimary,
      surfaceContainerHighest: Color(0xFFE7EEF7),
      outline: CricColors.lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: CricColors.lightBg,
      cardTheme: CardThemeData(
        color: CricColors.lightCard,
        elevation: 1,
        shadowColor: const Color(0x140F172A),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: CricColors.lightBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CricColors.royalBlue,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: Colors.white),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CricColors.royalBlue,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CricColors.royalBlue,
          side: const BorderSide(color: CricColors.royalBlue, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: CricColors.royalBlue,
        unselectedLabelColor: CricColors.lightTextSecondary,
        indicatorColor: CricColors.saffron,
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.royalBlue, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: const DividerThemeData(
        color: CricColors.lightBorder,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFFEFF4FA),
        selectedColor: CricColors.royalBlue.withValues(alpha: 0.16),
        side: const BorderSide(color: CricColors.lightBorder),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: CricColors.lightTextPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CricColors.saffron,
        foregroundColor: Colors.white,
      ),
    );
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: Color(0xFF3B82F6),
      onPrimary: Colors.white,
      secondary: CricColors.pitchGreen,
      onSecondary: Colors.white,
      tertiary: CricColors.amberBoundary,
      onTertiary: Colors.black,
      error: CricColors.wicketRed,
      onError: Colors.white,
      surface: CricColors.darkSurface,
      onSurface: CricColors.darkTextPrimary,
      surfaceContainerHighest: CricColors.darkCardElevated,
      outline: CricColors.darkBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: CricColors.darkBg,
      cardTheme: CardThemeData(
        color: CricColors.darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: CricColors.darkBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CricColors.darkSurface,
        foregroundColor: CricColors.darkTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CricColors.darkCardElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.amberBoundary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: const DividerThemeData(
        color: CricColors.darkBorder,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: CricColors.darkCardElevated,
        selectedColor: const Color(0xFF3B82F6).withValues(alpha: 0.3),
        side: const BorderSide(color: CricColors.darkBorder),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CricColors.saffron,
        foregroundColor: Colors.white,
      ),
    );
  }

  static Color parseHex(String hex, {Color fallback = CricColors.royalBlue}) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      final parsed = int.tryParse('FF$cleaned', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (cleaned.length == 8) {
      final parsed = int.tryParse(cleaned, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return fallback;
  }

  static const TextStyle tabular = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
