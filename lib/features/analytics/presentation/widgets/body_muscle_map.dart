import 'package:flutter/material.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';

/// A tappable region of the body diagram, standing in for one or more muscles.
class MuscleRegion {
  const MuscleRegion({
    required this.label,
    required this.muscles,
    required this.build,
  });

  final String label;
  final List<Muscle> muscles;
  final Path Function(Size size) build;

  double load(Map<Muscle, double> loads) =>
      muscles.fold(0.0, (sum, m) => sum + (loads[m] ?? 0));
}

// ── Normalized geometry helpers (body drawn in a 100 × 220 space) ──────────
Rect _rect(Size s, double cx, double cy, double w, double h) => Rect.fromCenter(
      center: Offset(cx / 100 * s.width, cy / 220 * s.height),
      width: w / 100 * s.width,
      height: h / 220 * s.height,
    );

double _r(Size s, double radius) => radius / 100 * s.width;

Path _rr(Size s, double cx, double cy, double w, double h, double radius) =>
    Path()..addRRect(RRect.fromRectAndRadius(_rect(s, cx, cy, w, h), Radius.circular(_r(s, radius))));

/// Mirrored rounded rect (left + right of centre).
Path _sym(Size s, double cx, double cy, double w, double h, double radius) {
  final p = Path();
  final rad = Radius.circular(_r(s, radius));
  p.addRRect(RRect.fromRectAndRadius(_rect(s, cx, cy, w, h), rad));
  p.addRRect(RRect.fromRectAndRadius(_rect(s, 100 - cx, cy, w, h), rad));
  return p;
}

/// Mirrored oval (left + right of centre).
Path _ovalSym(Size s, double cx, double cy, double w, double h) {
  final p = Path();
  p.addOval(_rect(s, cx, cy, w, h));
  p.addOval(_rect(s, 100 - cx, cy, w, h));
  return p;
}

/// Neutral humanoid silhouette drawn behind the muscle regions.
Path bodySilhouette(Size s) {
  final p = Path();
  p.addOval(_rect(s, 50, 20, 27, 27)); // head
  p.addRRect(RRect.fromRectAndRadius(_rect(s, 50, 36, 13, 16), Radius.circular(_r(s, 6)))); // neck
  p.addRRect(RRect.fromRectAndRadius(_rect(s, 50, 82, 40, 78), Radius.circular(_r(s, 16)))); // torso
  // arms
  final arm = Radius.circular(_r(s, 8));
  p.addRRect(RRect.fromRectAndRadius(_rect(s, 24, 96, 15, 92), arm));
  p.addRRect(RRect.fromRectAndRadius(_rect(s, 76, 96, 15, 92), arm));
  // legs
  final leg = Radius.circular(_r(s, 9));
  p.addRRect(RRect.fromRectAndRadius(_rect(s, 41, 164, 16, 108), leg));
  p.addRRect(RRect.fromRectAndRadius(_rect(s, 59, 164, 16, 108), leg));
  return p;
}

List<MuscleRegion> frontRegions() => [
      MuscleRegion(label: 'Chest', muscles: const [Muscle.chest], build: (s) => _sym(s, 39, 60, 22, 22, 7)),
      MuscleRegion(label: 'Shoulders', muscles: const [Muscle.frontDelts, Muscle.sideDelts], build: (s) => _ovalSym(s, 27, 54, 18, 18)),
      MuscleRegion(label: 'Biceps', muscles: const [Muscle.biceps], build: (s) => _sym(s, 24, 82, 13, 30, 6)),
      MuscleRegion(label: 'Forearms', muscles: const [Muscle.forearms], build: (s) => _sym(s, 21, 118, 12, 34, 6)),
      MuscleRegion(label: 'Abs', muscles: const [Muscle.abs], build: (s) => _rr(s, 50, 92, 20, 42, 6)),
      MuscleRegion(label: 'Obliques', muscles: const [Muscle.obliques], build: (s) => _sym(s, 38, 92, 7, 34, 5)),
      MuscleRegion(label: 'Quads', muscles: const [Muscle.quads], build: (s) => _sym(s, 41, 152, 16, 52, 8)),
      MuscleRegion(label: 'Calves', muscles: const [Muscle.calves], build: (s) => _sym(s, 42, 200, 12, 34, 6)),
    ];

List<MuscleRegion> backRegions() => [
      MuscleRegion(label: 'Traps', muscles: const [Muscle.traps], build: (s) => _rr(s, 50, 50, 30, 24, 8)),
      MuscleRegion(label: 'Shoulders', muscles: const [Muscle.rearDelts, Muscle.sideDelts], build: (s) => _ovalSym(s, 27, 56, 18, 18)),
      MuscleRegion(label: 'Upper back', muscles: const [Muscle.upperBack], build: (s) => _rr(s, 50, 74, 26, 22, 6)),
      MuscleRegion(label: 'Lats', muscles: const [Muscle.lats], build: (s) => _sym(s, 37, 92, 16, 30, 8)),
      MuscleRegion(label: 'Lower back', muscles: const [Muscle.lowerBack], build: (s) => _rr(s, 50, 112, 20, 18, 6)),
      MuscleRegion(label: 'Triceps', muscles: const [Muscle.triceps], build: (s) => _sym(s, 24, 82, 13, 30, 6)),
      MuscleRegion(label: 'Forearms', muscles: const [Muscle.forearms], build: (s) => _sym(s, 21, 118, 12, 34, 6)),
      MuscleRegion(label: 'Glutes', muscles: const [Muscle.glutes], build: (s) => _sym(s, 43, 132, 15, 20, 8)),
      MuscleRegion(label: 'Hamstrings', muscles: const [Muscle.hamstrings], build: (s) => _sym(s, 41, 162, 16, 46, 8)),
      MuscleRegion(label: 'Calves', muscles: const [Muscle.calves], build: (s) => _sym(s, 42, 202, 12, 34, 6)),
    ];

/// One front/back body view: paints the silhouette + load-shaded muscles and
/// routes taps to the muscle region under the finger.
class MuscleMapView extends StatelessWidget {
  const MuscleMapView({
    super.key,
    required this.regions,
    required this.muscleLoad,
    required this.onTapRegion,
    this.caption,
  });

  final List<MuscleRegion> regions;
  final Map<Muscle, double> muscleLoad;
  final ValueChanged<MuscleRegion> onTapRegion;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 100 / 220,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  for (final region in regions) {
                    if (region.build(size).contains(details.localPosition)) {
                      onTapRegion(region);
                      return;
                    }
                  }
                },
                child: CustomPaint(
                  size: size,
                  painter: _MuscleMapPainter(
                    regions: regions,
                    muscleLoad: muscleLoad,
                    colors: c,
                  ),
                ),
              );
            },
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(caption!, style: AppTypography.overline.copyWith(color: c.textTertiary)),
        ],
      ],
    );
  }
}

class _MuscleMapPainter extends CustomPainter {
  _MuscleMapPainter({
    required this.regions,
    required this.muscleLoad,
    required this.colors,
  });

  final List<MuscleRegion> regions;
  final Map<Muscle, double> muscleLoad;
  final AppColors colors;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      bodySilhouette(size),
      Paint()
        ..style = PaintingStyle.fill
        ..color = colors.surfaceSunken,
    );

    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = colors.surface;

    for (final region in regions) {
      final path = region.build(size);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.fill
          ..color = colors.heatmapForSets(region.load(muscleLoad)),
      );
      canvas.drawPath(path, border);
    }
  }

  @override
  bool shouldRepaint(_MuscleMapPainter old) =>
      old.muscleLoad != muscleLoad || old.colors != colors;
}
