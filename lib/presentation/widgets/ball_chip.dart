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

    final scheme = Theme.of(context).colorScheme;
    if (event.wicketType.isDismissal) {
      bg = CricColors.royalBlueDark; // Deep Blood Scarlet
      fg = Colors.white;
    } else if (event.runsOffBat == 6) {
      bg = CricColors.royalBlue; // Signal Scarlet #E3432F
      fg = Colors.white;
    } else if (event.runsOffBat == 4) {
      bg = CricColors.electricSky; // Hot Coral #FF6A52
      fg = const Color(0xFF1A0603);
    } else if (event.extraType == ExtraType.wide ||
        event.extraType == ExtraType.noBall ||
        event.extraType == ExtraType.penalty) {
      bg = scheme.surfaceContainerHighest;
      fg = CricColors.electricSky;
    } else if (event.runsOffBat > 0 ||
        event.extraType == ExtraType.bye ||
        event.extraType == ExtraType.legBye) {
      bg = scheme.surfaceContainerHighest;
      fg = scheme.onSurface;
    } else {
      bg = scheme.surface;
      fg = scheme.onSurface.withValues(alpha: 0.6);
    }

    return Container(
      constraints: BoxConstraints(minWidth: size, minHeight: size),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size / 2),
        border: Border.all(
          color: event.isFreeHit
              ? CricColors.electricSky
              : (event.runsOffBat >= 4 || event.wicketType.isDismissal)
                  ? Colors.transparent
                  : scheme.outline,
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
