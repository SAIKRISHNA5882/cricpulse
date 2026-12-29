import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/models/scorecard_models.dart';

/// Manhattan Bar Chart: runs per over with red wicket markers.
class ManhattanChart extends StatelessWidget {
  const ManhattanChart({
    super.key,
    required this.overs,
    this.title = 'Manhattan — Runs per Over',
    this.height = 200,
  });

  final List<OverSummary> overs;
  final String title;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            if (overs.isEmpty)
              SizedBox(
                height: height,
                child: const Center(child: Text('Complete an over to plot Manhattan chart.')),
              )
            else
              SizedBox(
                height: height,
                width: double.infinity,
                child: CustomPaint(
                  painter: _ManhattanPainter(
                    overs: overs,
                    axisColor: theme.colorScheme.outline,
                    labelColor: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ManhattanPainter extends CustomPainter {
  _ManhattanPainter({
    required this.overs,
    required this.axisColor,
    required this.labelColor,
  });

  final List<OverSummary> overs;
  final Color axisColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    final leftPad = 28.0;
    final bottomPad = 24.0;
    final topPad = 18.0;
    final chartW = size.width - leftPad - 8;
    final chartH = size.height - bottomPad - topPad;

    final maxRuns = math.max(10, overs.map((o) => o.runs).reduce(math.max));
    final axisPaint = Paint()
      ..color = axisColor
      ..strokeWidth = 1;

    // Horizontal grid lines
    for (var i = 0; i <= 4; i++) {
      final y = topPad + chartH * (1 - i / 4);
      canvas.drawLine(
        Offset(leftPad, y),
        Offset(size.width - 8, y),
        axisPaint..color = axisColor.withValues(alpha: 0.35),
      );
      final val = (maxRuns * i / 4).round();
      final tp = TextPainter(
        text: TextSpan(text: '$val', style: TextStyle(color: labelColor, fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    final slotW = chartW / math.max(1, overs.length);
    final barW = (slotW * 0.62).clamp(6.0, 34.0);

    for (var i = 0; i < overs.length; i++) {
      final over = overs[i];
      final barH = (over.runs / maxRuns) * chartH;
      final cx = leftPad + slotW * i + slotW / 2;
      final left = cx - barW / 2;
      final top = topPad + chartH - barH;

      final barColor = over.runs >= 15
          ? CricColors.amberBoundary
          : over.runs >= 10
              ? CricColors.pitchGreen
              : CricColors.electricSky;

      final rrect = RRect.fromRectAndCorners(
        Rect.fromLTWH(left, top, barW, math.max(barH, 2)),
        topLeft: const Radius.circular(6),
        topRight: const Radius.circular(6),
      );
      canvas.drawRRect(rrect, Paint()..color = barColor);

      // Wicket markers stacked above bar
      for (var w = 0; w < over.wickets; w++) {
        canvas.drawCircle(
          Offset(cx, top - 8 - w * 10),
          4,
          Paint()..color = CricColors.wicketRed,
        );
      }

      // Over label
      final tp = TextPainter(
        text: TextSpan(
          text: '${over.overNumber + 1}',
          style: TextStyle(color: labelColor, fontSize: 10, fontWeight: FontWeight.w600),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, topPad + chartH + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _ManhattanPainter oldDelegate) =>
      oldDelegate.overs != overs;
}

/// Worm Comparison Chart comparing cumulative runs of 1st vs 2nd innings.
class WormChart extends StatelessWidget {
  const WormChart({
    super.key,
    required this.firstInnings,
    this.secondInnings,
    required this.firstLabel,
    this.secondLabel,
    this.height = 200,
  });

  final List<OverSummary> firstInnings;
  final List<OverSummary>? secondInnings;
  final String firstLabel;
  final String? secondLabel;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Worm Comparison',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                _LegendDot(color: CricColors.electricSky, label: firstLabel),
                if (secondLabel != null) ...[
                  const SizedBox(width: 12),
                  _LegendDot(color: CricColors.pitchGreen, label: secondLabel!),
                ],
              ],
            ),
            const SizedBox(height: 12),
            if (firstInnings.isEmpty)
              SizedBox(
                height: height,
                child: const Center(child: Text('Complete an over to plot Worm chart.')),
              )
            else
              SizedBox(
                height: height,
                width: double.infinity,
                child: CustomPaint(
                  painter: _WormPainter(
                    first: firstInnings,
                    second: secondInnings ?? const [],
                    gridColor: theme.colorScheme.outline.withValues(alpha: 0.35),
                    labelColor: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _WormPainter extends CustomPainter {
  _WormPainter({
    required this.first,
    required this.second,
    required this.gridColor,
    required this.labelColor,
  });

  final List<OverSummary> first;
  final List<OverSummary> second;
  final Color gridColor;
  final Color labelColor;

  @override
  void paint(Canvas canvas, Size size) {
    final leftPad = 32.0;
    final bottomPad = 24.0;
    final topPad = 14.0;
    final chartW = size.width - leftPad - 10;
    final chartH = size.height - bottomPad - topPad;

    final maxOvers = math.max(
      math.max(first.length, second.length),
      2,
    );
    final maxFirst = first.isEmpty ? 0 : first.last.cumulativeRuns;
    final maxSecond = second.isEmpty ? 0 : second.last.cumulativeRuns;
    final maxRuns = math.max(20, math.max(maxFirst, maxSecond));

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 4; i++) {
      final y = topPad + chartH * (1 - i / 4);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width - 10, y), gridPaint);
      final val = (maxRuns * i / 4).round();
      final tp = TextPainter(
        text: TextSpan(text: '$val', style: TextStyle(color: labelColor, fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(2, y - tp.height / 2));
    }

    void drawSeries(List<OverSummary> series, Color color) {
      if (series.isEmpty) return;
      final path = Path()..moveTo(leftPad, topPad + chartH);
      for (var i = 0; i < series.length; i++) {
        final x = leftPad + ((i + 1) / maxOvers) * chartW;
        final y = topPad + chartH * (1 - series[i].cumulativeRuns / maxRuns);
        path.lineTo(x, y);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..strokeWidth = 2.8
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round,
      );

      for (var i = 0; i < series.length; i++) {
        final x = leftPad + ((i + 1) / maxOvers) * chartW;
        final y = topPad + chartH * (1 - series[i].cumulativeRuns / maxRuns);
        if (series[i].wickets > 0) {
          canvas.drawCircle(Offset(x, y), 4.5, Paint()..color = CricColors.wicketRed);
        } else {
          canvas.drawCircle(Offset(x, y), 3, Paint()..color = color);
        }
      }
    }

    drawSeries(first, CricColors.electricSky);
    drawSeries(second, CricColors.pitchGreen);

    for (var i = 0; i < maxOvers; i++) {
      final x = leftPad + ((i + 1) / maxOvers) * chartW;
      final tp = TextPainter(
        text: TextSpan(text: '${i + 1}', style: TextStyle(color: labelColor, fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, topPad + chartH + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _WormPainter oldDelegate) =>
      oldDelegate.first != first || oldDelegate.second != second;
}

/// Interactive Wagon Wheel visualizer (read-only OR tap-to-log shot location).
class WagonWheelChart extends StatelessWidget {
  const WagonWheelChart({
    super.key,
    required this.shots,
    this.size = 240,
    this.onTapPosition,
    this.selectedPoint,
  });

  final List<WagonShot> shots;
  final double size;
  final void Function(double x, double y)? onTapPosition;
  final Offset? selectedPoint;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: onTapPosition == null
          ? null
          : (details) {
              final dx = (details.localPosition.dx / size).clamp(0.05, 0.95);
              final dy = (details.localPosition.dy / size).clamp(0.05, 0.95);
              onTapPosition!(dx, dy);
            },
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          painter: _WagonWheelPainter(
            shots: shots,
            selectedPoint: selectedPoint,
          ),
        ),
      ),
    );
  }
}

class _WagonWheelPainter extends CustomPainter {
  _WagonWheelPainter({required this.shots, this.selectedPoint});

  final List<WagonShot> shots;
  final Offset? selectedPoint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.46;

    // Turf outfield
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF0E6F4E),
            const Color(0xFF084C35),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    // Boundary rope
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // 30-yard circle
    canvas.drawCircle(
      center,
      radius * 0.52,
      Paint()
        ..color = Colors.white30
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Pitch strip
    final pitchRect = Rect.fromCenter(
      center: center,
      width: radius * 0.14,
      height: radius * 0.34,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(pitchRect, const Radius.circular(3)),
      Paint()..color = const Color(0xFFD6B98C),
    );

    // Shot vectors
    for (final s in shots) {
      final target = Offset(s.x * size.width, s.y * size.height);
      final color = s.isWicket
          ? CricColors.wicketRed
          : s.runs == 6
              ? CricColors.amberBoundary
              : s.runs == 4
                  ? CricColors.electricSky
                  : s.runs >= 1
                      ? CricColors.pitchGreen
                      : Colors.white54;
      canvas.drawLine(
        center,
        target,
        Paint()
          ..color = color.withValues(alpha: 0.85)
          ..strokeWidth = s.runs >= 4 ? 2.4 : 1.6,
      );
      canvas.drawCircle(target, s.runs >= 4 ? 4 : 2.8, Paint()..color = color);
    }

    // Selected tap preview
    if (selectedPoint != null) {
      final target = Offset(
        selectedPoint!.dx * size.width,
        selectedPoint!.dy * size.height,
      );
      canvas.drawLine(
        center,
        target,
        Paint()
          ..color = CricColors.amberBoundary
          ..strokeWidth = 3,
      );
      canvas.drawCircle(target, 7, Paint()..color = CricColors.amberBoundary);
    }

    // Sector labels
    const labels = [
      ('LONG ON', 0.5, 0.08),
      ('LONG OFF', 0.5, 0.92),
      ('LEG', 0.09, 0.5),
      ('OFF', 0.91, 0.5),
    ];
    for (final (txt, lx, ly) in labels) {
      final tp = TextPainter(
        text: TextSpan(
          text: txt,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 8.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(size.width * lx - tp.width / 2, size.height * ly - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _WagonWheelPainter oldDelegate) =>
      oldDelegate.shots != shots || oldDelegate.selectedPoint != selectedPoint;
}

/// Pitch Map bounce tracker (Yorker / Full / Good / Short zones).
class PitchMapChart extends StatelessWidget {
  const PitchMapChart({
    super.key,
    required this.dots,
    this.width = 180,
    this.height = 240,
  });

  final List<PitchDot> dots;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(painter: _PitchMapPainter(dots: dots)),
    );
  }
}

class _PitchMapPainter extends CustomPainter {
  _PitchMapPainter({required this.dots});
  final List<PitchDot> dots;

  @override
  void paint(Canvas canvas, Size size) {
    final bg = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(12),
    );
    canvas.drawRRect(bg, Paint()..color = const Color(0xFFD9BE93));

    final zones = [
      ('YORKER', 0.14, const Color(0x33EF4444)),
      ('FULL', 0.30, const Color(0x33F59E0B)),
      ('GOOD', 0.50, const Color(0x3310B981)),
      ('SHORT', 0.78, const Color(0x330EA5E9)),
    ];
    for (final (label, yFrac, tint) in zones) {
      final y = size.height * yFrac;
      canvas.drawLine(
        Offset(8, y),
        Offset(size.width - 8, y),
        Paint()
          ..color = tint.withValues(alpha: 0.75)
          ..strokeWidth = 1,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(color: Colors.black54, fontSize: 8.5, fontWeight: FontWeight.w700),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(6, y - 12));
    }

    // Stumps at top (batter end)
    final stumpY = 16.0;
    for (var s = -1; s <= 1; s++) {
      canvas.drawCircle(
        Offset(size.width / 2 + s * 8, stumpY),
        2.5,
        Paint()..color = Colors.brown.shade900,
      );
    }

    for (final d in dots) {
      final p = Offset(d.x * size.width, d.y * size.height);
      final color = d.isWicket
          ? CricColors.wicketRed
          : d.runs >= 4
              ? CricColors.amberBoundary
              : CricColors.pitchGreenDark;
      canvas.drawCircle(p, 5, Paint()..color = color);
      canvas.drawCircle(
        p,
        5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PitchMapPainter oldDelegate) =>
      oldDelegate.dots != dots;
}
