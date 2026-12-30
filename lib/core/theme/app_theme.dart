import 'package:flutter/material.dart';

/// CricPulse Design DNA v3.0 — PRO PERFORMANCE LIGHT (Clean Daylight UI)
/// Engineered for outdoor sunlight legibility (players, umpires, scorers):
/// • Primary Background: #F8FAFC (Alabaster Off-White)
/// • Card / Surface:     #FFFFFF (Pure White + subtle 1px #E2E8F0 borders)
/// • Primary Text:       #0F172A (Deep Midnight Ink)
/// • Secondary Text:     #475569 (Slate Gray)
/// • Primary Accent:     #2563EB (Royal Athletic Blue)
/// • Secondary Accent:   #F97316 (Kinetic Blaze Orange)
class CricColors {
  const CricColors._();

  // Core Pro Performance Light Palette
  static const Color canvas = Color(0xFFF8FAFC); // Alabaster Off-White
  static const Color surface = Color(0xFFFFFFFF); // Pure White
  static const Color card = Color(0xFFFFFFFF); // Pure White card
  static const Color elevated = Color(0xFFF1F5F9); // Subtle inset surface
  static const Color border = Color(0xFFE2E8F0); // 1px subtle border

  static const Color primaryInk = Color(0xFF0F172A); // Deep Midnight Ink
  static const Color secondaryInk = Color(0xFF475569); // Slate Gray
  static const Color royalBlue = Color(0xFF2563EB); // Royal Athletic Blue
  static const Color royalBlueDark = Color(0xFF1D4ED8); // Deep Royal Blue
  static const Color blazeOrange = Color(0xFFF97316); // Kinetic Blaze Orange
  static const Color subtlePositive = Color(0xFF16A34A); // Outdoor Green dot

  // Compatibility semantic aliases mapped strictly to Pro Performance Light
  static const Color scarlet = royalBlue; // Primary Accent (#2563EB)
  static const Color scarletDeep = royalBlueDark; // Deeper Primary (#1D4ED8)
  static const Color coral = blazeOrange; // Secondary Accent (#F97316)
  static const Color ivory = primaryInk; // Primary Text (#0F172A)
  static const Color roseSand = secondaryInk; // Secondary Text (#475569)

  static const Color pitchGreen = royalBlue;
  static const Color pitchGreenDark = royalBlueDark;
  static const Color electricSky = royalBlue;
  static const Color saffron = blazeOrange;
  static const Color amberBoundary = blazeOrange;
  static const Color wicketRed = Color(0xFFDC2626); // Clear crimson for outs / LIVE dot
  static const Color freeHitViolet = blazeOrange;
  static const Color extraCyan = secondaryInk;
  static const Color orangeCap = blazeOrange;
  static const Color purpleCap = royalBlue;

  static const Color darkBg = canvas;
  static const Color darkSurface = surface;
  static const Color darkCard = card;
  static const Color darkCardElevated = elevated;
  static const Color darkBorder = border;
  static const Color darkTextPrimary = primaryInk;
  static const Color darkTextSecondary = secondaryInk;

  static const Color lightBg = canvas;
  static const Color lightSurface = surface;
  static const Color lightCard = card;
  static const Color lightBorder = border;
  static const Color lightTextPrimary = primaryInk;
  static const Color lightTextSecondary = secondaryInk;
}

class AppTheme {
  const AppTheme._();

  static ThemeData get daylight {
    const scheme = ColorScheme.light(
      primary: CricColors.royalBlue, // #2563EB
      onPrimary: Colors.white,
      secondary: CricColors.blazeOrange, // #F97316
      onSecondary: Colors.white,
      tertiary: CricColors.secondaryInk, // #475569
      onTertiary: Colors.white,
      error: CricColors.wicketRed, // #DC2626
      onError: Colors.white,
      surface: CricColors.surface, // #FFFFFF
      onSurface: CricColors.primaryInk, // #0F172A
      surfaceContainerHighest: CricColors.elevated, // #F1F5F9
      outline: CricColors.border, // #E2E8F0
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: CricColors.canvas, // #F8FAFC
      cardTheme: CardThemeData(
        color: CricColors.card, // #FFFFFF
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: CricColors.border, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: CricColors.surface,
        foregroundColor: CricColors.primaryInk,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        iconTheme: IconThemeData(color: CricColors.primaryInk),
        titleTextStyle: TextStyle(
          color: CricColors.primaryInk,
          fontSize: 18,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.3,
        ),
        shape: Border(
          bottom: BorderSide(color: CricColors.border, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: CricColors.royalBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.2),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: CricColors.primaryInk,
          backgroundColor: CricColors.surface,
          side: const BorderSide(color: CricColors.border, width: 1.2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CricColors.royalBlue,
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: CricColors.royalBlue,
        unselectedLabelColor: CricColors.secondaryInk,
        indicatorColor: CricColors.royalBlue,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: CricColors.border,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CricColors.elevated,
        labelStyle: const TextStyle(color: CricColors.secondaryInk),
        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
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
          borderSide: const BorderSide(color: CricColors.royalBlue, width: 1.8),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      dividerTheme: const DividerThemeData(
        color: CricColors.border,
        thickness: 1,
        space: 1,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: CricColors.surface,
        selectedColor: CricColors.royalBlue.withValues(alpha: 0.12),
        side: const BorderSide(color: CricColors.border),
        labelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: CricColors.primaryInk,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: CricColors.royalBlue,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: CricColors.surface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: const TextStyle(
          color: CricColors.primaryInk,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
        contentTextStyle: const TextStyle(
          color: CricColors.secondaryInk,
          fontSize: 13.5,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: CricColors.border),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: CricColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: CricColors.primaryInk,
        contentTextStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        behavior: SnackBarBehavior.floating,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: CricColors.royalBlue,
        foregroundColor: Colors.white,
      ),
    );
  }

  static ThemeData get light => daylight;
  static ThemeData get dark => daylight;
  static ThemeData get umbra => daylight;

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
