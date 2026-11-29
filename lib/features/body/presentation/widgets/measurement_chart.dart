import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
// `intl` also exports a `TextDirection`, which would shadow dart:ui's and break
// the TextPainter below.
import 'package:intl/intl.dart' hide TextDirection;

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';

/// One already-converted sample. The chart is deliberately unit-agnostic: the
/// caller resolves display units so the painter only ever deals in numbers.
class ChartSample extends Equatable {
  const ChartSample({required this.day, required this.value});

  final DateTime day;
  final double value;

  @override
  List<Object?> get props => [day, value];
}

/// Line chart of a measurement series: smoothed polyline, gradient fill,
/// dotted gridlines at the min/mid/max and an emphasised latest point.
/// Hand-painted rather than pulled from a charting package so it inherits the
/// app's tokens exactly — same approach as the analytics widgets.
class MeasurementChart extends StatelessWidget {
  const MeasurementChart({
    super.key,
    required this.samples,
    this.height = 184,
  });

  final List<ChartSample> samples;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _MeasurementChartPainter(
          samples: samples,
          accent: c.primary,
          gridColor: c.border,
          labelStyle: context.text.medium12.copyWith(color: c.textTertiary),
          haloColor: c.surface,
        ),
      ),
    );
  }
}

class _MeasurementChartPainter extends CustomPainter {
  const _MeasurementChartPainter({
    required this.samples,
    required this.accent,
    required this.gridColor,
    required this.labelStyle,
    required this.haloColor,
  });

  final List<ChartSample> samples;
  final Color accent;
  final Color gridColor;
  final TextStyle labelStyle;
  final Color haloColor;

  static const double _topPad = 12;
  static const double _bottomPad = 22;
  static const double _rightPad = 8;
  static const double _gutterGap = 8;

  @override
  void paint(Canvas canvas, Size size) {
    if (samples.isEmpty) return;

    final values = samples.map((s) => s.value).toList();
    final lowest = values.reduce(math.min);
    final highest = values.reduce(math.max);
    final spread = highest - lowest;
    // A flat series would collapse the vertical scale — pad it so the line
    // lands mid-plot instead of dividing by zero.
    final headroom =
        spread == 0 ? math.max(highest.abs() * 0.05, 0.5) : spread * 0.15;
    final yMin = lowest - headroom;
    final ySpan = (highest + headroom) - yMin;

    final maxLabel = _label(Formatters.decimal(highest));
    final minLabel = _label(Formatters.decimal(lowest));
    final gutter = math.max(maxLabel.width, minLabel.width) + _gutterGap;

    final plot = Rect.fromLTRB(
      gutter,
      _topPad,
      math.max(gutter + 1, size.width - _rightPad),
      math.max(_topPad + 1, size.height - _bottomPad),
    );

    double yFor(double v) => plot.bottom - (v - yMin) / ySpan * plot.height;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    final yHigh = yFor(highest);
    final yLow = yFor(lowest);
    for (final y in <double>{yHigh, yFor((highest + lowest) / 2), yLow}) {
      _dashedLine(canvas, y, plot, gridPaint);
    }

    maxLabel.paint(
      canvas,
      Offset(gutter - _gutterGap - maxLabel.width, yHigh - maxLabel.height / 2),
    );
    // A flat series collapses both labels onto the same gridline — show one.
    if ((yLow - yHigh).abs() > 1) {
      minLabel.paint(
        canvas,
        Offset(gutter - _gutterGap - minLabel.width, yLow - minLabel.height / 2),
      );
    }

    final firstMs = samples.first.day.millisecondsSinceEpoch;
    final msSpan =
        (samples.last.day.millisecondsSinceEpoch - firstMs).toDouble();
    final points = [
      for (final s in samples)
        Offset(
          msSpan <= 0
              ? plot.center.dx
              : plot.left +
                  (s.day.millisecondsSinceEpoch - firstMs) / msSpan * plot.width,
          yFor(s.value),
        ),
    ];

    // A single sample has no run to draw across, so extend it into a flat line.
    final strokePoints = points.length == 1
        ? [
            Offset(plot.left, points.first.dy),
            Offset(plot.right, points.first.dy),
          ]
        : points;
    final line = _smoothPath(strokePoints);

    final fill = Path.from(line)
      ..lineTo(strokePoints.last.dx, plot.bottom)
      ..lineTo(strokePoints.first.dx, plot.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            accent.withValues(alpha: 0.26),
            accent.withValues(alpha: 0.0),
          ],
        ).createShader(plot),
    );

    canvas.drawPath(
      line,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    final dot = Paint()..color = accent;
    for (var i = 0; i < points.length - 1; i++) {
      canvas.drawCircle(points[i], 2.6, dot);
    }
    final newest = points.last;
    canvas.drawCircle(newest, 9, Paint()..color = accent.withValues(alpha: 0.18));
    canvas.drawCircle(newest, 5.4, Paint()..color = haloColor);
    canvas.drawCircle(newest, 3.8, dot);

    final fmt = DateFormat.MMMd();
    final startLabel = _label(fmt.format(samples.first.day));
    final labelY = size.height - _bottomPad + 5;
    if (samples.length == 1) {
      startLabel.paint(
        canvas,
        Offset(plot.center.dx - startLabel.width / 2, labelY),
      );
    } else {
      startLabel.paint(canvas, Offset(plot.left, labelY));
      final endLabel = _label(fmt.format(samples.last.day));
      endLabel.paint(canvas, Offset(plot.right - endLabel.width, labelY));
    }
  }

  TextPainter _label(String value) {
    return TextPainter(
      text: TextSpan(
        text: value,
        style: labelStyle,
      ),
      textDirection: TextDirection.ltr,
    )..layout();
  }

  void _dashedLine(Canvas canvas, double y, Rect plot, Paint paint) {
    const dash = 3.0;
    const gap = 4.0;
    var x = plot.left;
    while (x < plot.right) {
      canvas.drawLine(
        Offset(x, y),
        Offset(math.min(x + dash, plot.right), y),
        paint,
      );
      x += dash + gap;
    }
  }

  /// Catmull-Rom style smoothing with a low tension so the curve stays close
  /// to the real samples instead of inventing peaks between them.
  Path _smoothPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    if (pts.length < 3) {
      for (final p in pts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      return path;
    }
    const tension = 0.16;
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = i == 0 ? pts[0] : pts[i - 1];
      final p1 = pts[i];
      final p2 = pts[i + 1];
      final p3 = i + 2 < pts.length ? pts[i + 2] : p2;
      path.cubicTo(
        p1.dx + (p2.dx - p0.dx) * tension,
        p1.dy + (p2.dy - p0.dy) * tension,
        p2.dx - (p3.dx - p1.dx) * tension,
        p2.dy - (p3.dy - p1.dy) * tension,
        p2.dx,
        p2.dy,
      );
    }
    return path;
  }

  @override
  bool shouldRepaint(_MeasurementChartPainter old) =>
      !listEquals(old.samples, samples) ||
      old.accent != accent ||
      old.gridColor != gridColor ||
      old.labelStyle != labelStyle ||
      old.haloColor != haloColor;
}
