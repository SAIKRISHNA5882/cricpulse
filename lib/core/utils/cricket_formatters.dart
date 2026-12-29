import 'package:intl/intl.dart';

class CricketFormatters {
  const CricketFormatters._();

  /// Converts legal ball count to cricket overs notation (e.g., 27 balls -> "4.3").
  static String ballsToOvers(int legalBalls, {int ballsPerOver = 6}) {
    if (ballsPerOver <= 0) return '0.0';
    final completedOvers = legalBalls ~/ ballsPerOver;
    final rem = legalBalls % ballsPerOver;
    return '$completedOvers.$rem';
  }

  /// Formats decimal run rate / strike rate / economy cleanly.
  static String rate(double value, {int decimals = 2}) {
    if (value.isNaN || value.isInfinite) return '0.00';
    return value.toStringAsFixed(decimals);
  }

  /// Formats Net Run Rate with explicit sign (+0.842 / -0.315).
  static String nrr(double value) {
    if (value.isNaN || value.isInfinite) return '0.000';
    final sign = value > 0 ? '+' : '';
    return '$sign${value.toStringAsFixed(3)}';
  }

  static String shortDate(DateTime dt) => DateFormat('d MMM, HH:mm').format(dt);
  static String dateOnly(DateTime dt) => DateFormat('d MMM yyyy').format(dt);

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'P';
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  static String shortPlayerName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.length <= 1) return fullName;
    return '${parts.first[0]}. ${parts.last}';
  }
}
