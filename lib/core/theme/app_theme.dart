import 'package:flutter/material.dart';

/// CricPulse Design DNA v2.0 — Derived directly from:
/// • Umbra (uberdesigner.ai/t/umbra): #070404 #0F0807 #E3432F #FF6A52 #B8200F #F6DDD6 #C9A7A0
/// • Lumora & Kimi (getlayers.ai): near-black calm, hairline borders, sports precision
/// • Ascend (getlayers.ai/layer/ascend): deep graphite + luminous mint radar glow
///
/// Strict 3-tier token discipline: NO rainbow palettes.
class CricColors {
  const CricColors._();

  // Primary Palette — UMBRA (Obsidian & Signal Scarlet)
  static const Color pitchGreen = Color(0xFF34D399); // Ascend Mint (subtle semantic positive/saved)
  static const Color pitchGreenDark = Color(0xFF059669);
  static const Color royalBlue = Color(0xFFE3432F); // Mapped to Signal Scarlet (single hero accent)
  static const Color royalBlueDark = Color(0xFFB8200F); // Deep Blood Scarlet
  static const Color electricSky = Color(0xFFFF6A52); // Hot Coral highlight
  static const Color saffron = Color(0xFFE3432F); // Scarlet CTA
  static const Color amberBoundary = Color(0xFFFF6A52); // Hot Coral boundary glow
  static const Color wicketRed = Color(0xFFE3432F); // Scarlet wicket
  static const Color freeHitViolet = Color(0xFFFF8F7A); // Luminous Coral-Peach free hit
  static const Color extraCyan = Color(0xFFC9A7A0); // Muted Rose-Sand extras
  static const Color orangeCap = Color(0xFFFF6A52);
  static const Color purpleCap = Color(0xFFC9A7A0);

  // Umbra Surfaces (Default Theme)
  static const Color darkBg = Color(0xFF070404);
  static const Color darkSurface = Color(0xFF0F0807);
  static const Color darkCard = Color(0xFF150C0B);
  static const Color darkCardElevated = Color(0xFF1F1311);
  static const Color darkBorder = Color(0xFF2E1D19);
  static const Color darkTextPrimary = Color(0xFFF6DDD6);
  static const Color darkTextSecondary = Color(0xFFC9A7A0);

  // Alternate Palette — ASCEND (Graphite & Luminous Mint)
  static const Color ascendBg = Color(0xFF090B0E);
  static const Color ascendSurface = Color(0xFF11151B);
  static const Color ascendCard = Color(0xFF151B23);
  static const Color ascendCardElevated = Color(0xFF1D2530);
  static const Color ascendBorder = Color(0xFF263040);
  static const Color ascendAccent = Color(0xFF34D399);
  static const Color ascendAccentHot = Color(0xFF6EE7B7);
  static const Color ascendTextPrimary = Color(0xFFF3F6FA);
  static const Color ascendTextSecondary = Color(0xFF94A3B8);

  // Kept as aliases for light/dark compatibility
  static const Color lightBg = ascendBg;
  static const Color lightSurface = ascendSurface;
  static const Color lightCard = ascendCard;
  static const Color lightBorder = ascendBorder;
  static const Color lightTextPrimary = ascendTextPrimary;
  static const Color lightTextSecondary = ascendTextSecondary;
}

class AppTheme {
  const AppTheme._();

  /// DEFAULT: UMBRA — Obsidian & Signal Scarlet (high-contrast sports cinema)
  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: CricColors.royalBlue, // #E3432F
      onPrimary: Color(0xFFFFF5F2),
      secondary: CricColors.electricSky, // #FF6A52
      onSecondary: Color(0xFF1A0603),
      tertiary: CricColors.pitchGreen, // #34D399
      onTertiary: Color(0xFF052E16),
      error: Color(0xFFFF4D4D),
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
        iconTheme: IconThemeData(color: CricColors.darkTextPrimary),
        titleTextStyle: TextStyle(
          color: CricColors.darkTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CricColors.royalBlue,
          foregroundColor: const Color(0xFFFFF5F2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.3),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CricColors.darkTextPrimary,
          side: const BorderSide(color: CricColors.darkBorder, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CricColors.darkTextSecondary,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: CricColors.darkTextPrimary,
        unselectedLabelColor: CricColors.darkTextSecondary,
        indicatorColor: CricColors.royalBlue,
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CricColors.darkCardElevated,
        labelStyle: const TextStyle(color: CricColors.darkTextSecondary),
        hintStyle: const TextStyle(color: Color(0xFF8C726D)),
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
          borderSide: const BorderSide(color: CricColors.royalBlue, width: 1.6),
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
        selectedColor: CricColors.royalBlue.withValues(alpha: 0.24),
        side: const BorderSide(color: CricColors.darkBorder),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: CricColors.darkTextPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: CricColors.darkSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: CricColors.darkBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: CricColors.darkSurface,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CricColors.royalBlue,
        foregroundColor: Colors.white,
      ),
    );
  }

  /// ALTERNATE TOGGLE: ASCEND — Deep Graphite & Luminous Mint
  static ThemeData get light {
    const scheme = ColorScheme.dark(
      primary: CricColors.ascendAccent, // #34D399
      onPrimary: Color(0xFF042F1E),
      secondary: CricColors.ascendAccentHot,
      onSecondary: Color(0xFF042F1E),
      tertiary: CricColors.royalBlue,
      onTertiary: Colors.white,
      error: CricColors.royalBlue,
      onError: Colors.white,
      surface: CricColors.ascendSurface,
      onSurface: CricColors.ascendTextPrimary,
      surfaceContainerHighest: CricColors.ascendCardElevated,
      outline: CricColors.ascendBorder,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: CricColors.ascendBg,
      cardTheme: CardThemeData(
        color: CricColors.ascendCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: CricColors.ascendBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CricColors.ascendSurface,
        foregroundColor: CricColors.ascendTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: CricColors.ascendTextPrimary),
        titleTextStyle: TextStyle(
          color: CricColors.ascendTextPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.4,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CricColors.ascendAccent,
          foregroundColor: const Color(0xFF042F1E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CricColors.ascendTextPrimary,
          side: const BorderSide(color: CricColors.ascendBorder, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: CricColors.ascendTextPrimary,
        unselectedLabelColor: CricColors.ascendTextSecondary,
        indicatorColor: CricColors.ascendAccent,
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CricColors.ascendCardElevated,
        labelStyle: const TextStyle(color: CricColors.ascendTextSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.ascendBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.ascendBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.ascendAccent, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: const DividerThemeData(
        color: CricColors.ascendBorder,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: CricColors.ascendCardElevated,
        selectedColor: CricColors.ascendAccent.withValues(alpha: 0.2),
        side: const BorderSide(color: CricColors.ascendBorder),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: CricColors.ascendTextPrimary,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: CricColors.ascendSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: CricColors.ascendBorder),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: CricColors.ascendSurface,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CricColors.ascendAccent,
        foregroundColor: Color(0xFF042F1E),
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
