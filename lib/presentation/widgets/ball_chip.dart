import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/ball_event.dart';

class BallChip extends StatelessWidget {
  const BallChip({super.key, required this.event, this.size = 32});

  final BallEvent event;
  final double size;

  @override
  Widget build(BuildContext context) {
    final token = event.shortToken;
    Color bg;
    Color fg = Colors.white;
    Color borderColor = Colors.transparent;

    if (event.wicketType.isDismissal) {
      bg = CricColors.wicketRed; // High-contrast Crimson for wickets
      fg = Colors.white;
    } else if (event.runsOffBat == 6) {
      bg = CricColors.blazeOrange; // Kinetic Blaze Orange (#F97316)
      fg = Colors.white;
    } else if (event.runsOffBat == 4) {
      bg = CricColors.royalBlue; // Royal Athletic Blue (#2563EB)
      fg = Colors.white;
    } else if (event.extraType == ExtraType.wide ||
        event.extraType == ExtraType.noBall ||
        event.extraType == ExtraType.penalty) {
      bg = const Color(0xFFFFF7ED);
      fg = const Color(0xFFC2410C);
      borderColor = const Color(0xFFFDBA74);
    } else if (event.runsOffBat > 0 ||
        event.extraType == ExtraType.bye ||
        event.extraType == ExtraType.legBye) {
      bg = const Color(0xFFEFF6FF);
      fg = const Color(0xFF1E40AF);
      borderColor = const Color(0xFFBFDBFE);
    } else {
      bg = CricColors.elevated;
      fg = CricColors.secondaryInk;
      borderColor = const Color(0xFFCBD5E1);
    }

    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(
          color: event.isFreeHit ? CricColors.blazeOrange : borderColor,
          width: event.isFreeHit ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            token,
            style: TextStyle(
              color: fg,
              fontSize: token.length > 2 ? 10 : 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
