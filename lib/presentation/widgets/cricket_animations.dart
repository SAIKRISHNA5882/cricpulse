import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

enum CelebrationType { batAndBall, four, six, wicket, strikeSwap }

/// Full-screen animated cricket celebration overlay:
/// - `six`: Rocket shoots up & bursts into golden fireworks ("BOOM! SIX! 🚀")
/// - `four`: Boundary wave + flying cricket bat & ball ("FOUR! BOUNDARY!")
/// - `wicket`: Stumps shatter and fly apart ("OUT! WICKET FALLEN!")
/// - `batAndBall`: Crisp swinging bat hitting ball across pitch
/// - `strikeSwap`: Quick crossing indicator when batters change strike
class CricketCelebrationOverlay extends StatefulWidget {
  const CricketCelebrationOverlay({
    super.key,
    required this.type,
    required this.subtitle,
    this.onDone,
  });

  final CelebrationType type;
  final String subtitle;
  final VoidCallback? onDone;

  @override
  State<CricketCelebrationOverlay> createState() =>
      _CricketCelebrationOverlayState();
}

class _CricketCelebrationOverlayState extends State<CricketCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    final durationMs = switch (widget.type) {
      CelebrationType.six => 1900,
      CelebrationType.wicket => 1700,
      CelebrationType.four => 1400,
      CelebrationType.batAndBall => 850,
      CelebrationType.strikeSwap => 800,
    };
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: durationMs),
    )..forward().whenComplete(() {
        if (mounted) widget.onDone?.call();
      });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;
          final fade = t > 0.78 ? (1.0 - (t - 0.78) / 0.22).clamp(0.0, 1.0) : 1.0;

          final (bgColor, badgeColor, title) = switch (widget.type) {
            CelebrationType.six => (
                const Color(0x990F172A),
                CricColors.saffron,
                'BOOM! SIX!',
              ),
            CelebrationType.four => (
                const Color(0x660F172A),
                CricColors.royalBlue,
                'FOUR! BOUNDARY!',
              ),
            CelebrationType.wicket => (
                const Color(0xA6450A0A),
                CricColors.wicketRed,
                'OUT! WICKET!',
              ),
            CelebrationType.batAndBall => (
                Colors.transparent,
                CricColors.pitchGreen,
                widget.subtitle,
              ),
            CelebrationType.strikeSwap => (
                Colors.transparent,
                CricColors.royalBlue,
                'STRIKE CHANGED',
              ),
          };

          if (widget.type == CelebrationType.batAndBall ||
              widget.type == CelebrationType.strikeSwap) {
            return Opacity(
              opacity: fade,
              child: Align(
                alignment: const Alignment(0, -0.35),
                child: SizedBox(
                  width: 260,
                  height: 90,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (widget.type == CelebrationType.batAndBall)
                        CustomPaint(
                          size: const Size(260, 90),
                          painter: _BatBallPainter(progress: t),
                        ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: badgeColor,
                          borderRadius: BorderRadius.circular(30),
                          boxShadow: [
                            BoxShadow(
                              color: badgeColor.withValues(alpha: 0.45),
                              blurRadius: 14,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              widget.type == CelebrationType.strikeSwap
                                  ? Icons.swap_horiz_rounded
                                  : Icons.sports_cricket_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final scale = t < 0.25
              ? Curves.elasticOut.transform((t / 0.25).clamp(0.0, 1.0))
              : 1.0 + math.sin(t * math.pi * 2) * 0.04;

          return Opacity(
            opacity: fade,
            child: Container(
              color: bgColor,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CustomPaint(
                    painter: switch (widget.type) {
                      CelebrationType.six => _RocketFireworksPainter(progress: t),
                      CelebrationType.wicket => _ShatteringStumpsPainter(progress: t),
                      _ => _BoundaryConfettiPainter(progress: t),
                    },
                  ),
                  Center(
                    child: Transform.scale(
                      scale: scale.clamp(0.1, 1.3),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 28),
                        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: widget.type == CelebrationType.six
                                ? [const Color(0xFFE3432F), const Color(0xFFFF6A52)]
                                : widget.type == CelebrationType.wicket
                                    ? [const Color(0xFF7F1D1D), const Color(0xFFB8200F)]
                                    : [const Color(0xFF1F1311), const Color(0xFFE3432F)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(26),
                          border: Border.all(color: const Color(0xFFF6DDD6), width: 2.5),
                          boxShadow: [
                            BoxShadow(
                              color: badgeColor.withValues(alpha: 0.65),
                              blurRadius: 32,
                              spreadRadius: 4,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              switch (widget.type) {
                                CelebrationType.six => '🚀',
                                CelebrationType.wicket => '🎯',
                                _ => '🏏',
                              },
                              style: const TextStyle(fontSize: 44),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                            if (widget.subtitle.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                widget.subtitle,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Animated swinging cricket bat hitting a red leather ball across the screen.
class _BatBallPainter extends CustomPainter {
  _BatBallPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.25, size.height * 0.65);

    // Bat swing rotation
    final swingAngle = -0.9 + progress * 1.45;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(swingAngle);
    final batPaint = Paint()..color = const Color(0xFFD6A86E);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-6, -42, 12, 34),
        const Radius.circular(3),
      ),
      batPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-2.5, -58, 5, 18),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF1E293B),
    );
    canvas.restore();

    // Flying red ball trail
    final ballX = size.width * (0.2 + progress * 0.7);
    final ballY = size.height * (0.6 - math.sin(progress * math.pi) * 0.45);
    canvas.drawCircle(
      Offset(ballX, ballY),
      9,
      Paint()..color = const Color(0xFFDC2626),
    );
    canvas.drawCircle(
      Offset(ballX - 2, ballY - 2),
      2.5,
      Paint()..color = Colors.white70,
    );
  }

  @override
  bool shouldRepaint(covariant _BatBallPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Rocket shooting upwards and exploding into saffron/gold fireworks for a SIX!
class _RocketFireworksPainter extends CustomPainter {
  _RocketFireworksPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final colors = [
      const Color(0xFFFDE047),
      const Color(0xFFFB923C),
      const Color(0xFFEF4444),
      const Color(0xFF38BDF8),
      const Color(0xFF4ADE80),
      Colors.white,
    ];

    if (progress < 0.25) {
      // Rocket shooting up from bottom center
      final rise = progress / 0.25;
      final rx = size.width * 0.5;
      final ry = size.height * (0.95 - rise * 0.6);
      canvas.drawLine(
        Offset(rx, ry + 55),
        Offset(rx, ry),
        Paint()
          ..color = const Color(0xFFFDE047)
          ..strokeWidth = 6
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(Offset(rx, ry), 8, Paint()..color = Colors.white);
      return;
    }

    // Multiple bursts across sky
    final burstT = ((progress - 0.22) / 0.78).clamp(0.0, 1.0);
    final centers = [
      Offset(size.width * 0.5, size.height * 0.32),
      Offset(size.width * 0.22, size.height * 0.28),
      Offset(size.width * 0.78, size.height * 0.26),
      Offset(size.width * 0.28, size.height * 0.72),
      Offset(size.width * 0.74, size.height * 0.70),
    ];

    for (var b = 0; b < centers.length; b++) {
      final c = centers[b];
      final localT = ((burstT - b * 0.08) / 0.85).clamp(0.0, 1.0);
      if (localT <= 0) continue;
      final maxR = (b == 0 ? 180.0 : 120.0) * Curves.easeOut.transform(localT);
      final alpha = (1.0 - localT * 0.8).clamp(0.0, 1.0);
      for (var i = 0; i < 18; i++) {
        final angle = (i / 18) * math.pi * 2 + b * 0.3;
        final x = c.dx + math.cos(angle) * maxR;
        final y = c.dy + math.sin(angle) * maxR + localT * localT * 36;
        final color = colors[(i + b) % colors.length].withValues(alpha: alpha);
        canvas.drawLine(
          Offset(c.dx + math.cos(angle) * (maxR * 0.55),
              c.dy + math.sin(angle) * (maxR * 0.55) + localT * localT * 18),
          Offset(x, y),
          Paint()
            ..color = color
            ..strokeWidth = 3.5
            ..strokeCap = StrokeCap.round,
        );
        canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _RocketFireworksPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Shattering wooden cricket stumps + flying bails for a WICKET!
class _ShatteringStumpsPainter extends CustomPainter {
  _ShatteringStumpsPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final baseCenter = Offset(size.width / 2, size.height * 0.78);
    final stumpPaint = Paint()..color = const Color(0xFFFDE68A);
    final bailPaint = Paint()..color = const Color(0xFFFCA5A5);

    final scatter = Curves.easeOut.transform(progress.clamp(0.0, 1.0));

    // Three stumps flying apart
    final offsets = [
      (-32.0 - scatter * 90, -scatter * 40, -scatter * 1.4),
      (0.0, -scatter * 110, scatter * 0.6),
      (32.0 + scatter * 95, -scatter * 30, scatter * 1.5),
    ];

    for (final (dx, dy, angle) in offsets) {
      canvas.save();
      canvas.translate(baseCenter.dx + dx, baseCenter.dy + dy);
      canvas.rotate(angle);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-7, -75, 14, 150),
          const Radius.circular(6),
        ),
        stumpPaint,
      );
      canvas.restore();
    }

    // Two bails cartwheeling into the air
    for (var i = -1; i <= 1; i += 2) {
      canvas.save();
      canvas.translate(
        baseCenter.dx + i * (25 + scatter * 140),
        baseCenter.dy - 90 - scatter * 140,
      );
      canvas.rotate(i * scatter * 6.0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-20, -4, 40, 8),
          const Radius.circular(4),
        ),
        bailPaint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ShatteringStumpsPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Crisp blue/green/gold confetti streamers for FOUR!
class _BoundaryConfettiPainter extends CustomPainter {
  _BoundaryConfettiPainter({required this.progress});
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final palette = [
      const Color(0xFF38BDF8),
      const Color(0xFFFDE047),
      const Color(0xFF4ADE80),
      Colors.white,
    ];
    for (var i = 0; i < 36; i++) {
      final angle = (i / 36) * math.pi * 2;
      final dist = (40 + (i % 4) * 35) + progress * 220;
      final x = size.width / 2 + math.cos(angle) * dist;
      final y = size.height / 2 + math.sin(angle) * dist + progress * 55;
      final alpha = (1.0 - progress * 0.7).clamp(0.0, 1.0);
      canvas.drawCircle(
        Offset(x, y),
        6,
        Paint()..color = palette[i % palette.length].withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BoundaryConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Small animated cricket bat + ball badge widget used in the AppBar / headers.
class AnimatedCricketEmblem extends StatefulWidget {
  const AnimatedCricketEmblem({super.key, this.size = 34});
  final double size;

  @override
  State<AnimatedCricketEmblem> createState() => _AnimatedCricketEmblemState();
}

class _AnimatedCricketEmblemState extends State<AnimatedCricketEmblem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final angle = math.sin(_ctrl.value * math.pi * 2) * 0.14;
        return Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [CricColors.saffron, CricColors.amberBoundary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
            ],
          ),
          child: Transform.rotate(
            angle: angle,
            child: Icon(
              Icons.sports_cricket_rounded,
              size: widget.size * 0.62,
              color: Colors.white,
            ),
          ),
        );
      },
    );
  }
}
