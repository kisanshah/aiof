import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path_drawing/path_drawing.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';

/// The two anatomical figures. Each asset is one whole, correctly-proportioned
/// body drawn in a shared viewBox, so front and back line up side by side and
/// nothing has to be stitched or rescaled at render time.
enum BodyFigure {
  front('assets/body/front.svg'),
  back('assets/body/back.svg');

  const BodyFigure(this.asset);
  final String asset;
}

/// Maps each `<g id="…">` in the artwork onto the app's [Muscle] values.
///
/// A group may stand for more than one muscle where the drawing does not
/// separate them (the deltoid heads, the hands drawn with the forearms). Such a
/// group shades by its heaviest member so no logged work goes invisible.
const Map<String, List<Muscle>> _groupMuscles = {
  // Back
  'traps': [Muscle.traps],
  'traps-middle': [Muscle.upperBack],
  'rear-shoulders': [Muscle.rearDelts, Muscle.sideDelts],
  'lats': [Muscle.lats],
  'lowerback': [Muscle.lowerBack],
  'triceps': [Muscle.triceps],
  'glutes': [Muscle.glutes],
  'hamstrings': [Muscle.hamstrings],
  // Front
  'front-shoulders': [Muscle.frontDelts, Muscle.sideDelts],
  'chest': [Muscle.chest],
  'abdominals': [Muscle.abs],
  'obliques': [Muscle.obliques],
  'biceps': [Muscle.biceps],
  'quads': [Muscle.quads],
  // Shared
  'forearms': [Muscle.forearms],
  'hands': [Muscle.forearms],
  'calves': [Muscle.calves],
};

/// One drawable from the artwork. [muscles] is empty for the silhouette, which
/// is stroked (not filled) in the outline colour.
class _Shape {
  const _Shape(this.path, this.muscles, {this.strokeWidth});

  final Path path;
  final List<Muscle> muscles;

  /// Non-null for the outline strokes, in source (viewBox) units.
  final double? strokeWidth;

  bool get isOutline => strokeWidth != null;
}

class _Figure {
  const _Figure(this.viewBox, this.shapes);
  final Size viewBox;
  final List<_Shape> shapes;
}

final Map<BodyFigure, _Figure> _figures = {};

final RegExp _viewBoxRe =
    RegExp(r'viewBox="\s*([-\d.]+)[,\s]+([-\d.]+)[,\s]+([\d.]+)[,\s]+([\d.]+)');
final RegExp _defsRe = RegExp(r'<defs[\s\S]*?</defs>');
final RegExp _tagRe = RegExp(r'<\s*(/?)\s*(g|path|line)\b([^>]*)>');
final RegExp _hiddenRe = RegExp(r'\bclass="[^"]*\bhidden\b');
final RegExp _idRe = RegExp(r'\bid="([^"]*)"');
final RegExp _dRe = RegExp(r'\bd="([^"]*)"');
final RegExp _fillRe = RegExp(r'\bfill="([^"]*)"');
final RegExp _strokeWidthRe = RegExp(r'\bstroke-width="([\d.]+)"');

double? _num(String attrs, String name) =>
    double.tryParse(RegExp('\\b$name="([-\\d.]+)"').firstMatch(attrs)?.group(1) ?? '');

/// Walks the SVG once, tracking `<g>` nesting so every shape knows which named
/// group it belongs to. Shapes keep document order, which puts the silhouette
/// strokes on top of the muscle fills where the artwork intends them.
///
/// The source carries joint markers the app has no use for in groups marked
/// `hidden`; those (and `<defs>`) are dropped so the figure shows muscles only.
_Figure _parse(String raw) {
  final vb = _viewBoxRe.firstMatch(raw);
  final viewBox = vb == null
      ? const Size(660.46, 1206.46)
      : Size(double.parse(vb.group(3)!), double.parse(vb.group(4)!));

  raw = raw.replaceAll(_defsRe, '');

  final shapes = <_Shape>[];
  final groups = <({String id, bool hidden})>[];

  for (final match in _tagRe.allMatches(raw)) {
    final closing = match.group(1) == '/';
    final tag = match.group(2)!;
    final attrs = match.group(3) ?? '';

    if (tag == 'g') {
      if (closing) {
        if (groups.isNotEmpty) groups.removeLast();
      } else if (!attrs.trimRight().endsWith('/')) {
        // Nested unnamed groups inherit the enclosing group's identity.
        groups.add((
          id: _idRe.firstMatch(attrs)?.group(1) ??
              (groups.isEmpty ? '' : groups.last.id),
          hidden: _hiddenRe.hasMatch(attrs),
        ));
      }
      continue;
    }
    if (closing || groups.any((g) => g.hidden)) continue;

    Path? path;
    if (tag == 'path') {
      final d = _dRe.firstMatch(attrs)?.group(1);
      if (d == null || d.isEmpty) continue;
      try {
        path = parseSvgPathData(d);
      } catch (_) {
        continue;
      }
    } else {
      final x1 = _num(attrs, 'x1');
      final y1 = _num(attrs, 'y1');
      final x2 = _num(attrs, 'x2');
      final y2 = _num(attrs, 'y2');
      if (x1 == null || y1 == null || x2 == null || y2 == null) continue;
      path = Path()
        ..moveTo(x1, y1)
        ..lineTo(x2, y2);
    }

    // `fill="none"` is what separates the silhouette strokes from muscle fills.
    if (_fillRe.firstMatch(attrs)?.group(1) == 'none') {
      final width =
          double.tryParse(_strokeWidthRe.firstMatch(attrs)?.group(1) ?? '') ?? 3.5;
      shapes.add(_Shape(path, const [], strokeWidth: width));
      continue;
    }

    final group = groups.isEmpty ? '' : groups.last.id;
    shapes.add(_Shape(path, _groupMuscles[group] ?? const []));
  }

  return _Figure(viewBox, shapes);
}

/// Loads and parses both figures (call once before render). Each is handled
/// independently so one unreadable asset never blocks the other.
Future<void> preloadBodySvgs() async {
  for (final figure in BodyFigure.values) {
    if (_figures.containsKey(figure)) continue;
    try {
      _figures[figure] = _parse(await rootBundle.loadString(figure.asset));
    } catch (_) {
      // Asset missing or unparseable — that figure simply renders empty.
    }
  }
}

bool get bodySvgsReady =>
    BodyFigure.values.every((f) => _figures.containsKey(f));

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

typedef _Op = ({Path path, Color color, double? strokeWidth});
typedef _Hit = ({Path path, Muscle muscle});

/// One whole-body figure with each named muscle group shaded by its own load
/// and independently tappable.
class SvgBodyView extends StatelessWidget {
  const SvgBodyView({
    super.key,
    required this.figure,
    required this.muscleLoad,
    required this.onTapMuscle,
    this.caption,
  });

  final BodyFigure figure;
  final Map<Muscle, double> muscleLoad;
  final ValueChanged<Muscle> onTapMuscle;
  final String? caption;

  /// The muscle a multi-muscle group answers for: the one carrying the load the
  /// shading is showing, so tapping a hot group never opens an empty breakdown.
  Muscle _dominant(List<Muscle> muscles) {
    var best = muscles.first;
    for (final m in muscles.skip(1)) {
      if ((muscleLoad[m] ?? 0) > (muscleLoad[best] ?? 0)) best = m;
    }
    return best;
  }

  double _load(List<Muscle> muscles) {
    var max = 0.0;
    for (final m in muscles) {
      max = math.max(max, muscleLoad[m] ?? 0);
    }
    return max;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final outlineColor = c.textPrimary.withValues(alpha: 0.55);
    final seamColor = c.textPrimary.withValues(alpha: 0.18);
    final parsed = _figures[figure];
    final viewBox = parsed?.viewBox ?? const Size(660.46, 1206.46);

    return Column(
      children: [
        AspectRatio(
          aspectRatio: viewBox.width / viewBox.height,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              final ops = <_Op>[];
              final hits = <_Hit>[];

              if (parsed != null) {
                final scale = math.min(
                  size.width / viewBox.width,
                  size.height / viewBox.height,
                );
                final m = _matrix(
                  scale,
                  (size.width - viewBox.width * scale) / 2,
                  (size.height - viewBox.height * scale) / 2,
                );

                // Three passes: every fill, then the seams that divide
                // neighbouring muscles, then the silhouette. Seams drawn after
                // all fills means a later muscle can't paint over its
                // neighbour's edge and merge the two into one blob.
                final fills = <_Op>[];
                final seams = <_Op>[];
                final outlines = <_Op>[];

                for (final shape in parsed.shapes) {
                  final path = shape.path.transform(m);
                  if (shape.isOutline) {
                    outlines.add((
                      path: path,
                      color: outlineColor,
                      // Keep the line readable once the figure is scaled down.
                      strokeWidth: math.max(0.8, shape.strokeWidth! * scale),
                    ));
                    continue;
                  }
                  fills.add((
                    path: path,
                    color: shape.muscles.isEmpty
                        ? c.heatmap0
                        : c.heatmapForSets(_load(shape.muscles)),
                    strokeWidth: null,
                  ));
                  // Faint enough to read as a crease rather than a border, but
                  // enough to tell two equally-shaded muscles apart.
                  seams.add((
                    path: path,
                    color: seamColor,
                    strokeWidth: math.max(0.6, 2 * scale),
                  ));
                  if (shape.muscles.isNotEmpty) {
                    hits.add((path: path, muscle: _dominant(shape.muscles)));
                  }
                }

                ops
                  ..addAll(fills)
                  ..addAll(seams)
                  ..addAll(outlines);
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
          Text(caption!,
              style: context.text.overline.copyWith(color: c.textTertiary)),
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
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final op in ops) {
      final width = op.strokeWidth;
      paint
        ..color = op.color
        ..style = width == null ? PaintingStyle.fill : PaintingStyle.stroke;
      if (width != null) paint.strokeWidth = width;
      canvas.drawPath(op.path, paint);
    }
  }

  @override
  bool shouldRepaint(_BodyPainter old) => true;
}
