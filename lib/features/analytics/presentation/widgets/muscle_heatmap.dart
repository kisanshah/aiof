import 'package:flutter/material.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/analytics_models.dart';
import 'svg_body_map.dart';

String _fmtSets(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// Front + back muscle-activation heatmap (composed from the anatomical SVG
/// segments) with a legend and tap-through to a per-muscle breakdown. PRD 2.5.A.
class MuscleHeatmap extends StatefulWidget {
  const MuscleHeatmap({super.key, required this.data});

  final AnalyticsData data;

  @override
  State<MuscleHeatmap> createState() => _MuscleHeatmapState();
}

class _MuscleHeatmapState extends State<MuscleHeatmap> {
  bool _ready = bodySvgsReady;

  @override
  void initState() {
    super.initState();
    if (!_ready) {
      preloadBodySvgs().then((_) {
        if (mounted) setState(() => _ready = true);
      });
    }
  }

  void _showMuscle(BuildContext context, Muscle muscle) {
    final contributions = [
      ...(widget.data.muscleContributions[muscle] ?? const <MuscleContribution>[])
    ]..sort((a, b) => b.sets.compareTo(a.sets));
    final total = widget.data.muscleLoad[muscle] ?? 0;

    showAppBottomSheet(
      context,
      isScrollControlled: false,
      builder: (sheetContext) {
        final c = sheetContext.colors;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              SheetHeader(
                title: muscle.label,
                subtitle: '${_fmtSets(total)} weighted sets this period',
                onClose: () => Navigator.of(sheetContext).pop(),
              ),
              if (contributions.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('No sets logged for these muscles yet.',
                        style: context.text.regular14.copyWith(color: c.textTertiary)),
                  ),
                )
              else
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
                    children: [
                      for (final contrib in contributions)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: c.heatmapForSets(contrib.sets),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(contrib.exerciseName,
                                    style: context.text.regular14
                                        .copyWith(color: c.textPrimary)),
                              ),
                              Text('${_fmtSets(contrib.sets)} sets',
                                  style: context.text.semibold13
                                      .copyWith(color: c.textSecondary)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const SizedBox(
        height: 300,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final load = widget.data.muscleLoad;
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: SvgBodyView(
                segments: frontSegments(),
                muscleLoad: load,
                caption: 'FRONT',
                onTapMuscle: (m) => _showMuscle(context, m),
              ),
            ),
            const SizedBox(width: AppSpacing.xl),
            Expanded(
              child: SvgBodyView(
                segments: backSegments(),
                muscleLoad: load,
                caption: 'BACK',
                onTapMuscle: (m) => _showMuscle(context, m),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        const _HeatLegend(),
      ],
    );
  }
}

class _HeatLegend extends StatelessWidget {
  const _HeatLegend();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget swatch(Color color, String label) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, borderRadius: AppRadii.rSm),
            ),
            const SizedBox(width: 5),
            Text(label, style: context.text.medium12.copyWith(color: c.textTertiary)),
          ],
        );
    return Wrap(
      spacing: AppSpacing.lg,
      runSpacing: AppSpacing.sm,
      alignment: WrapAlignment.center,
      children: [
        swatch(c.heatmap0, '0 sets'),
        swatch(c.heatmap1, '1–3'),
        swatch(c.heatmap2, '4–8'),
        swatch(c.heatmap3, '9+'),
      ],
    );
  }
}
