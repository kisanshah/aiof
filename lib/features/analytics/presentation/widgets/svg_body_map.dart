import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_drawing/path_drawing.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';

/// A source SVG segment plus a classifier that maps each muscle path (by its
/// normalized position) to a [Muscle], so muscles shade/tap independently.
///
/// Layout composes into one figure: the torso ([heightFrac] > 0) sets the body
/// width; each following segment is scaled so its width is [widthRatio] of the
/// segment above and pulled up by [overlap] to hide the seam.
class BodySegment {
  const BodySegment({
    required this.asset,
    required this.classify,
    this.heightFrac = 0,
    this.widthRatio = 0,
    this.overlap = 0,
  });

  final String asset;
  final Muscle Function(double nx, double ny) classify;
  final double heightFrac;
  final double widthRatio;
  final double overlap;
}

// ── Per-segment classifiers (derived from the paths' measured positions) ────
Muscle _quads(double nx, double ny) => Muscle.quads;
Muscle _calves(double nx, double ny) => Muscle.calves;
Muscle _backThighs(double nx, double ny) =>
    ny < 0.34 ? Muscle.glutes : Muscle.hamstrings;

Muscle _frontTorso(double nx, double ny) {
  final cx = (nx - 0.5).abs();
  if (ny < 0.28) return cx < 0.08 ? Muscle.traps : Muscle.frontDelts;
  if (ny < 0.48) return cx > 0.22 ? Muscle.sideDelts : Muscle.chest;
  if (ny < 0.60) return cx > 0.28 ? Muscle.biceps : Muscle.chest;
  if (cx > 0.30) return Muscle.biceps;
  if (cx > 0.13) return Muscle.obliques;
  return Muscle.abs;
}

Muscle _backTorso(double nx, double ny) {
  final cx = (nx - 0.5).abs();
  if (nx < 0.2 || nx > 0.8) {
    return ny < 0.45 ? Muscle.rearDelts : Muscle.triceps;
  }
  if (ny < 0.30) return Muscle.traps;
  if (ny < 0.46) {
    if (cx > 0.28) return Muscle.rearDelts;
    if (cx > 0.15) return Muscle.upperBack;
    return Muscle.traps;
  }
  if (ny < 0.72) return Muscle.lats;
  return Muscle.lowerBack;
}

const List<BodySegment> _front = [
  BodySegment(asset: 'assets/body/front_torso.svg', classify: _frontTorso, heightFrac: 0.44),
  BodySegment(asset: 'assets/body/front_thighs.svg', classify: _quads, widthRatio: 0.72, overlap: 0.03),
  BodySegment(asset: 'assets/body/front_calves.svg', classify: _calves, widthRatio: 0.82, overlap: 0.02),
];

const List<BodySegment> _back = [
  BodySegment(asset: 'assets/body/back_torso.svg', classify: _backTorso, heightFrac: 0.44),
  BodySegment(asset: 'assets/body/back_thighs.svg', classify: _backThighs, widthRatio: 0.74, overlap: 0.03),
  BodySegment(asset: 'assets/body/back_calves.svg', classify: _calves, widthRatio: 0.82, overlap: 0.02),
];

List<BodySegment> frontSegments() => _front;
List<BodySegment> backSegments() => _back;

/// A classified path: [muscle] is null for the navy silhouette/outline.
class _MPath {
  const _MPath(this.path, this.muscle);
  final Path path;
  final Muscle? muscle;
}

final Map<String, List<_MPath>> _classified = {};
final Map<String, Rect> _bounds = {};

final RegExp _tagRe = RegExp(r'<path\b[^>]*>');
final RegExp _dRe = RegExp(r'\bd="([^"]*)"');
final RegExp _fillRe = RegExp(r'\bfill="([^"]*)"');

/// Loads + parses + classifies the segment SVGs (call once before render). Each
/// segment is handled independently — one failing asset never leaves the maps in
/// an inconsistent state or blocks the others — and [_bounds]/[_classified] are
/// only committed together, so a readable segment always has both.
Future<void> preloadBodySvgs() async {
  for (final seg in [..._front, ..._back]) {
    if (_classified.containsKey(seg.asset)) continue;
    try {
      final raw = await rootBundle.loadString(seg.asset);

      final paths = <Path>[];
      final isMuscle = <bool>[];
      for (final match in _tagRe.allMatches(raw)) {
        final tag = match.group(0)!;
        final d = _dRe.firstMatch(tag)?.group(1);
        if (d == null || d.isEmpty) continue;
        final fill = _fillRe.firstMatch(tag)?.group(1);
        try {
          paths.add(parseSvgPathData(d));
          isMuscle.add(fill != '#484f69');
        } catch (_) {}
      }

      Rect? b;
      for (final p in paths) {
        final pb = p.getBounds();
        b = b == null ? pb : b.expandToInclude(pb);
      }
      final bounds = b ?? Rect.zero;

      final list = <_MPath>[];
      for (var i = 0; i < paths.length; i++) {
        if (!isMuscle[i] || bounds.width == 0 || bounds.height == 0) {
          list.add(_MPath(paths[i], null));
          continue;
        }
        final pb = paths[i].getBounds();
        final nx = ((pb.left + pb.right) / 2 - bounds.left) / bounds.width;
        final ny = ((pb.top + pb.bottom) / 2 - bounds.top) / bounds.height;
        list.add(_MPath(paths[i], seg.classify(nx, ny)));
      }

      // Commit both maps together so a segment is never half-loaded.
      _bounds[seg.asset] = bounds;
      _classified[seg.asset] = list;
    } catch (_) {
      // Asset missing or unparseable — skip it; the figure renders what loaded.
    }
  }
}

/// True once every segment has been loaded into both maps.
bool get bodySvgsReady => [..._front, ..._back]
    .every((s) => _bounds.containsKey(s.asset) && _classified.containsKey(s.asset));

Float64List _matrix(double scale, double tx, double ty) {
  final m = Float64List(16);
  m[0] = scale;
  m[5] = scale;
  m[10] = 1;
  m[15] = 1;
  m[12] = tx;
  m[13] = ty;
  return m;
}

typedef _Op = ({Path path, Color color});
typedef _Hit = ({Path path, Muscle muscle});

class _Geo {
  _Geo(this.seg, this.scale, this.drawW, this.drawH, this.topRel);
  final BodySegment seg;
  double scale;
  double drawW;
  double drawH;
  double topRel;
}

/// A single front/back figure composed from the parsed, per-muscle-tinted SVG
/// segments. Each muscle is shaded by its own load and is independently tappable.
class SvgBodyView extends StatelessWidget {
  const SvgBodyView({
    super.key,
    required this.segments,
    required this.muscleLoad,
    required this.onTapMuscle,
    this.caption,
  });

  final List<BodySegment> segments;
  final Map<Muscle, double> muscleLoad;
  final ValueChanged<Muscle> onTapMuscle;
  final String? caption;

  /// Connected layout: torso sets the width; legs are scaled to a fraction of
  /// the segment above and overlapped; the whole figure is vertically centred.
  List<_Geo> _layout(Size size) {
    final geos = <_Geo>[];
    var cursor = 0.0;
    var prevW = 0.0;
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final bounds = _bounds[seg.asset];
      if (bounds == null || bounds.width == 0 || bounds.height == 0) continue;
      final double scale = i == 0
          ? (seg.heightFrac * size.height) / bounds.height
          : (prevW * seg.widthRatio) / bounds.width;
      final drawW = bounds.width * scale;
      final drawH = bounds.height * scale;
      final topRel = i == 0 ? 0.0 : cursor - seg.overlap * size.height;
      geos.add(_Geo(seg, scale, drawW, drawH, topRel));
      cursor = topRel + drawH;
      prevW = drawW;
    }
    if (geos.isEmpty) return geos;

    // Fit the whole figure inside the box (by the tighter of width/height),
    // then centre it — so the composed body never spills past its bounds.
    final total = cursor;
    final maxW = geos.map((g) => g.drawW).reduce(math.max);
    final fit = math.min(size.height * 0.98 / total, size.width * 0.98 / maxW);
    final yOffset = (size.height - total * fit) / 2;
    for (final g in geos) {
      g.scale *= fit;
      g.drawW *= fit;
      g.drawH *= fit;
      g.topRel = g.topRel * fit + yOffset;
    }
    return geos;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final outlineColor = c.textPrimary.withValues(alpha: 0.62);
    return Column(
      children: [
        AspectRatio(
          aspectRatio: 0.44,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              final ops = <_Op>[];
              final hits = <_Hit>[];
              for (final g in _layout(size)) {
                final bounds = _bounds[g.seg.asset];
                final classified = _classified[g.seg.asset];
                if (bounds == null || classified == null) continue;
                final tx = (size.width - g.drawW) / 2 - bounds.left * g.scale;
                final ty = g.topRel - bounds.top * g.scale;
                final m = _matrix(g.scale, tx, ty);
                for (final mp in classified) {
                  final tp = mp.path.transform(m);
                  if (mp.muscle == null) {
                    ops.add((path: tp, color: outlineColor));
                  } else {
                    ops.add((
                      path: tp,
                      color: c.heatmapForSets(muscleLoad[mp.muscle] ?? 0),
                    ));
                    hits.add((path: tp, muscle: mp.muscle!));
                  }
                }
              }
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) {
                  for (final hit in hits.reversed) {
                    if (hit.path.contains(details.localPosition)) {
                      onTapMuscle(hit.muscle);
                      return;
                    }
                  }
                },
                child: CustomPaint(size: size, painter: _BodyPainter(ops)),
              );
            },
          ),
        ),
        if (caption != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(caption!, style: context.text.overline.copyWith(color: c.textTertiary)),
        ],
      ],
    );
  }
}

class _BodyPainter extends CustomPainter {
  _BodyPainter(this.ops);
  final List<_Op> ops;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    for (final op in ops) {
      canvas.drawPath(op.path, paint..color = op.color);
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) => true;
}
