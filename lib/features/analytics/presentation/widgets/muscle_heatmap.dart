import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/analytics_models.dart';
import 'body_muscle_map.dart';

String _fmtSets(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

/// Front + back muscle-activation heatmap with a legend and tap-through to a
/// per-muscle breakdown. PRD 2.5.A.
class MuscleHeatmap extends StatelessWidget {
  const MuscleHeatmap({super.key, required this.data});

  final AnalyticsData data;

  void _showRegion(BuildContext context, MuscleRegion region) {
    final merged = <String, double>{};
    for (final muscle in region.muscles) {
      for (final contrib in data.muscleContributions[muscle] ??
          const <MuscleContribution>[]) {
        merged[contrib.exerciseName] =
            (merged[contrib.exerciseName] ?? 0) + contrib.sets;
      }
    }
    final contributions = merged.entries
        .map((e) => MuscleContribution(exerciseName: e.key, sets: e.value))
        .toList()
      ..sort((a, b) => b.sets.compareTo(a.sets));
    final total = region.load(data.muscleLoad);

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
                title: region.label,
                subtitle: '${_fmtSets(total)} weighted sets this period',
                onClose: () => Navigator.of(sheetContext).pop(),
              ),
              if (contributions.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('No sets logged for this muscle yet.',
                        style: AppTypography.bodyMd.copyWith(color: c.textTertiary)),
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
                                    style: AppTypography.bodyMd
                                        .copyWith(color: c.textPrimary)),
                              ),
                              Text('${_fmtSets(contrib.sets)} sets',
                                  style: AppTypography.label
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
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: MuscleMapView(
                regions: frontRegions(),
                muscleLoad: data.muscleLoad,
                caption: 'FRONT',
                onTapRegion: (r) => _showRegion(context, r),
              ),
            ),
            const SizedBox(width: AppSpacing.xl),
            Expanded(
              child: MuscleMapView(
                regions: backRegions(),
                muscleLoad: data.muscleLoad,
                caption: 'BACK',
                onTapRegion: (r) => _showRegion(context, r),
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
            Text(label, style: AppTypography.caption.copyWith(color: c.textTertiary)),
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
