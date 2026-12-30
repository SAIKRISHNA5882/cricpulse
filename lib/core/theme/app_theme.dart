import 'package:flutter/material.dart';

/// CricPulse Design DNA v2.1 — LOCKED TO UMBRA (Obsidian & Signal Scarlet)
/// Source: https://uberdesigner.ai/t/umbra + Kimi (Sports) + Lumora (Calm)
///
/// Exact palette:
/// • Void / Canvas:     #070404
/// • Surface:           #0F0807
/// • Card:              #150C0B
/// • Elevated Surface:  #1F1311
/// • Hairline Border:   #2E1D19
/// • Primary Scarlet:   #E3432F
/// • Hot Coral:         #FF6A52
/// • Deep Blood Red:    #B8200F
/// • Warm Ivory Text:   #F6DDD6
/// • Muted Rose-Sand:   #C9A7A0
class CricColors {
  const CricColors._();

  // Core Umbra Palette
  static const Color canvas = Color(0xFF070404);
  static const Color surface = Color(0xFF0F0807);
  static const Color card = Color(0xFF150C0B);
  static const Color elevated = Color(0xFF1F1311);
  static const Color border = Color(0xFF2E1D19);

  static const Color scarlet = Color(0xFFE3432F);
  static const Color scarletDeep = Color(0xFFB8200F);
  static const Color coral = Color(0xFFFF6A52);
  static const Color ivory = Color(0xFFF6DDD6);
  static const Color roseSand = Color(0xFFC9A7A0);
  static const Color subtlePositive = Color(0xFF6EE7B7); // tiny status dot only

  // Unified semantic aliases (strict Umbra discipline — zero rainbow drift!)
  static const Color pitchGreen = coral; // subtle hot coral accent
  static const Color pitchGreenDark = scarlet;
  static const Color royalBlue = scarlet;
  static const Color royalBlueDark = scarletDeep;
  static const Color electricSky = coral;
  static const Color saffron = scarlet;
  static const Color amberBoundary = coral;
  static const Color wicketRed = scarlet;
  static const Color freeHitViolet = Color(0xFFFF8F7A);
  static const Color extraCyan = roseSand;
  static const Color orangeCap = coral;
  static const Color purpleCap = roseSand;

  static const Color darkBg = canvas;
  static const Color darkSurface = surface;
  static const Color darkCard = card;
  static const Color darkCardElevated = elevated;
  static const Color darkBorder = border;
  static const Color darkTextPrimary = ivory;
  static const Color darkTextSecondary = roseSand;

  static const Color lightBg = canvas;
  static const Color lightSurface = surface;
  static const Color lightCard = card;
  static const Color lightBorder = border;
  static const Color lightTextPrimary = ivory;
  static const Color lightTextSecondary = roseSand;
}

class AppTheme {
  const AppTheme._();

  static ThemeData get umbra {
    const scheme = ColorScheme.dark(
      primary: CricColors.scarlet, // #E3432F
      onPrimary: Color(0xFFFFF5F2),
      secondary: CricColors.coral, // #FF6A52
      onSecondary: Color(0xFF1A0603),
      tertiary: CricColors.roseSand, // #C9A7A0
      onTertiary: Color(0xFF1A0603),
      error: CricColors.scarletDeep, // #B8200F
      onError: Colors.white,
      surface: CricColors.surface,
      onSurface: CricColors.ivory,
      surfaceContainerHighest: CricColors.elevated,
      outline: CricColors.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: CricColors.canvas,
      cardTheme: CardThemeData(
        color: CricColors.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: CricColors.border, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CricColors.surface,
        foregroundColor: CricColors.ivory,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: IconThemeData(color: CricColors.ivory),
        titleTextStyle: TextStyle(
          color: CricColors.ivory,
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.6,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CricColors.scarlet,
          foregroundColor: const Color(0xFFFFF5F2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.3),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CricColors.ivory,
          side: const BorderSide(color: CricColors.border, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CricColors.roseSand,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: CricColors.ivory,
        unselectedLabelColor: CricColors.roseSand,
        indicatorColor: CricColors.scarlet,
        indicatorSize: TabBarIndicatorSize.tab,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CricColors.elevated,
        labelStyle: const TextStyle(color: CricColors.roseSand),
        hintStyle: const TextStyle(color: Color(0xFF8C726D)),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: CricColors.scarlet, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: const DividerThemeData(
        color: CricColors.border,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: CricColors.elevated,
        selectedColor: CricColors.scarlet.withValues(alpha: 0.25),
        side: const BorderSide(color: CricColors.border),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: CricColors.ivory,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: CricColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: CricColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: CricColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CricColors.scarlet,
        foregroundColor: Color(0xFFFFF5F2),
      ),
    );
  }

  static ThemeData get dark => umbra;
  static ThemeData get light => umbra;

  static Color parseHex(String hex, {Color fallback = CricColors.scarlet}) {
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
