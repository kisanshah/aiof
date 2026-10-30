import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/body_models.dart';

/// At-a-glance tile for one measurement type: latest reading plus the change
/// across the series currently in view.
class MeasurementSummaryCard extends StatelessWidget {
  const MeasurementSummaryCard({
    super.key,
    required this.series,
    this.onTap,
    this.selected = false,
  });

  final MeasurementSeries series;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final units = context.units;
    final type = series.type;
    final latest = series.latest;

    return Material(
      color: selected ? c.primarySoft : c.surface,
      borderRadius: AppRadii.rLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rLg,
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
          Text(
            type.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.text.medium12.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  latest == null
                      ? '—'
                      : Formatters.decimal(
                          type.toDisplay(units, latest.valueMetric),
                        ),
                  style: context.text.numericLg.copyWith(color: c.textPrimary),
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  type.unitSuffix(units),
                  style: context.text.semibold13.copyWith(color: c.textTertiary),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _DeltaChip(type: type, deltaMetric: series.delta, units: units),
            ],
          ),
        ),
      ),
    );
  }
}

/// Signed change pill. Direction is judged against the type — a shrinking waist
/// is progress, a shrinking chest is not.
class _DeltaChip extends StatelessWidget {
  const _DeltaChip({
    required this.type,
    required this.deltaMetric,
    required this.units,
  });

  final MeasurementType type;
  final double? deltaMetric;
  final UnitSystem units;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final raw = deltaMetric;
    if (raw == null) {
      return InfoPill(label: 'No data', color: c.textTertiary);
    }

    final shown = type.toDisplay(units, raw);
    final flat = shown.abs() < 0.05;
    final improving = type.lowerIsBetter ? shown < 0 : shown > 0;
    final tint = flat ? c.textTertiary : (improving ? c.success : c.danger);

    return InfoPill(
      label: '${Formatters.signedDelta(flat ? 0.0 : shown)} '
          '${type.unitSuffix(units)}',
      icon: flat
          ? null
          : (shown > 0
              ? HugeIcons.strokeRoundedArrowUp01
              : HugeIcons.strokeRoundedArrowDown01),
      color: tint,
      background: tint.withValues(alpha: 0.12),
    );
  }
}
