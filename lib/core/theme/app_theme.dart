import 'package:flutter/material.dart';

class CricColors {
  const CricColors._();

  static const Color pitchGreen = Color(0xFF10B981);
  static const Color pitchGreenDark = Color(0xFF059669);
  static const Color electricSky = Color(0xFF0EA5E9);
  static const Color amberBoundary = Color(0xFFF59E0B);
  static const Color wicketRed = Color(0xFFEF4444);
  static const Color freeHitViolet = Color(0xFF8B5CF6);
  static const Color extraCyan = Color(0xFF06B6D4);
  static const Color orangeCap = Color(0xFFF97316);
  static const Color purpleCap = Color(0xFFA855F7);

  static const Color darkBg = Color(0xFF0B1120);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkCard = Color(0xFF162032);
  static const Color darkCardElevated = Color(0xFF1E293B);
  static const Color darkBorder = Color(0xFF283548);
  static const Color darkTextPrimary = Color(0xFFF8FAFC);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  static const Color lightBg = Color(0xFFF1F5F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFCBD5E1);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);
}

class AppTheme {
  const AppTheme._();

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: CricColors.pitchGreen,
      onPrimary: Color(0xFF042F1E),
      secondary: CricColors.electricSky,
      onSecondary: Colors.white,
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
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: CricColors.darkBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CricColors.darkBg,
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
          borderSide: const BorderSide(color: CricColors.pitchGreen, width: 1.5),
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
        selectedColor: CricColors.pitchGreen.withValues(alpha: 0.2),
        side: const BorderSide(color: CricColors.darkBorder),
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  static ThemeData get light {
    const scheme = ColorScheme.light(
      primary: CricColors.pitchGreenDark,
      onPrimary: Colors.white,
      secondary: CricColors.electricSky,
      onSecondary: Colors.white,
      error: CricColors.wicketRed,
      onError: Colors.white,
      surface: CricColors.lightSurface,
      onSurface: CricColors.lightTextPrimary,
      surfaceContainerHighest: Color(0xFFE2E8F0),
      outline: CricColors.lightBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: CricColors.lightBg,
      cardTheme: CardThemeData(
        color: CricColors.lightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: CricColors.lightBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CricColors.lightSurface,
        foregroundColor: CricColors.lightTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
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
          borderSide: const BorderSide(color: CricColors.pitchGreenDark, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: const DividerThemeData(
        color: CricColors.lightBorder,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static Color parseHex(String hex, {Color fallback = CricColors.electricSky}) {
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
