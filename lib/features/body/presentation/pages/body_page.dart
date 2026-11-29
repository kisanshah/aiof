import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/body_models.dart';
import '../cubit/body_cubit.dart';
import '../widgets/log_measurement_sheet.dart';
import '../widgets/measurement_chart.dart';

/// The weight tracker — bodyweight history with a trend chart. (Named BodyPage
/// for the existing route; only bodyweight is surfaced.)
@RoutePage()
class BodyPage extends StatefulWidget {
  const BodyPage({super.key});

  @override
  State<BodyPage> createState() => _BodyPageState();
}

class _BodyPageState extends State<BodyPage> {
  final BodyCubit _cubit = getIt<BodyCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<bool> _confirmDelete(MeasurementPoint point) async {
    final c = context.colors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete entry?'),
        content: Text(
          '${point.type.label} from '
          '${DateFormat.yMMMd().format(point.day)} will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Cancel', style: TextStyle(color: c.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Delete', style: TextStyle(color: c.danger)),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Deletes on confirm but always reports "not dismissed": the cubit reload is
  /// what drops the row, so a dismissed Dismissible never lingers in the tree.
  Future<bool> _confirmAndDelete(MeasurementPoint point) async {
    if (await _confirmDelete(point)) await _cubit.delete(point.id);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(title: const Text('Weight')),
        floatingActionButton: Builder(
          builder: (context) => FloatingActionButton.extended(
            onPressed: () => showLogMeasurementSheet(
              context,
              type: MeasurementType.bodyweight,
            ),
            backgroundColor: c.primary,
            foregroundColor: c.onPrimary,
            icon: const Icon(HugeIcons.strokeRoundedAdd01),
            label: const Text('Log weight'),
          ),
        ),
        body: BlocBuilder<BodyCubit, BodyState>(
          builder: (context, state) {
            if (state.isLoading && state.series.isEmpty) {
              return Center(child: CircularProgressIndicator(color: c.primary));
            }

            final units = context.units;
            final selected = state.seriesFor(MeasurementType.bodyweight);
            final entries = selected.points.reversed.toList();

            return RefreshIndicator.adaptive(
              color: c.primary,
              onRefresh: () => _cubit.load(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.sm,
                  AppSpacing.screen,
                  100,
                ),
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                children: [
                  _WeightHero(series: selected, units: units),
                  const SizedBox(height: AppSpacing.lg),
                  AppSegmentedControl<BodyRange>(
                    value: state.range,
                    onChanged: _cubit.setRange,
                    segments: [
                      for (final range in BodyRange.values)
                        AppSegment(value: range, label: range.label),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: AppRadii.rXl,
                      boxShadow: AppElevation.level1(c, dark: context.isDark),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: 'Trend',
                          subtitle: _trendSubtitle(selected, units),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (selected.isEmpty)
                          EmptyState(
                            compact: true,
                            icon: HugeIcons.strokeRoundedBodyWeight,
                            title: 'Nothing logged yet',
                            message:
                                'Add a weight entry to start the trend.',
                          )
                        else
                          MeasurementChart(
                            samples: [
                              for (final point in selected.points)
                                ChartSample(
                                  day: point.day,
                                  value: MeasurementType.bodyweight
                                      .toDisplay(units, point.valueMetric),
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  if (entries.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xl),
                    SectionHeader(
                      title: 'Entries',
                      subtitle: '${entries.length} logged · swipe to delete',
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final point in entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: Dismissible(
                          key: ValueKey(point.id),
                          direction: DismissDirection.endToStart,
                          background: const _DeleteBackground(),
                          confirmDismiss: (_) => _confirmAndDelete(point),
                          child: _EntryTile(
                            point: point,
                            units: units,
                            onTap: () => showLogMeasurementSheet(
                              context,
                              type: point.type,
                              existing: point,
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Headline for the chart card — the recent movement matters more than the
  /// raw window, so this reports the 30-day change regardless of range.
  String _trendSubtitle(MeasurementSeries series, UnitSystem units) {
    final delta = series.deltaOverLast30Days;
    if (delta == null) return 'No entries in this range';
    final shown = series.type.toDisplay(units, delta);
    if (shown.abs() < 0.05) return 'No change in the last 30 days';
    return '${Formatters.signedDelta(shown)} '
        '${series.type.unitSuffix(units)} in the last 30 days';
  }
}

/// The current-weight hero: big latest value with its 30-day movement.
class _WeightHero extends StatelessWidget {
  const _WeightHero({required this.series, required this.units});

  final MeasurementSeries series;
  final UnitSystem units;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final latest = series.latest;
    final value = latest == null
        ? null
        : MeasurementType.bodyweight.toDisplay(units, latest.valueMetric);
    final delta = series.deltaOverLast30Days;
    final deltaShown = delta == null
        ? null
        : MeasurementType.bodyweight.toDisplay(units, delta);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rXl,
        boxShadow: AppElevation.level1(c, dark: context.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('CURRENT WEIGHT',
              style: context.text.overline.copyWith(color: c.textTertiary)),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value == null ? '—' : Formatters.decimal(value),
                style: context.text.numericXl.copyWith(color: c.textPrimary),
              ),
              if (value != null) ...[
                const SizedBox(width: 6),
                Text(units.weightUnit,
                    style:
                        context.text.semibold16.copyWith(color: c.textSecondary)),
              ],
            ],
          ),
          if (deltaShown != null && deltaShown.abs() >= 0.05) ...[
            const SizedBox(height: AppSpacing.sm),
            _DeltaChip(deltaShown: deltaShown, units: units),
          ],
        ],
      ),
    );
  }
}

/// The 30-day movement chip. For bodyweight, down is tinted success-green.
class _DeltaChip extends StatelessWidget {
  const _DeltaChip({required this.deltaShown, required this.units});

  final double deltaShown;
  final UnitSystem units;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final down = deltaShown < 0;
    // Weight has no inherently "good" direction, so stay neutral — the arrow
    // conveys direction without judging it.
    final tint = c.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: AppRadii.rPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            down
                ? HugeIcons.strokeRoundedArrowDown01
                : HugeIcons.strokeRoundedArrowUp01,
            size: 15,
            color: tint,
          ),
          const SizedBox(width: 5),
          Text(
            '${Formatters.signedDelta(deltaShown)} ${units.weightUnit} · 30 days',
            style: context.text.semibold13.copyWith(color: tint),
          ),
        ],
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.point,
    required this.units,
    required this.onTap,
  });

  final MeasurementPoint point;
  final UnitSystem units;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final note = point.note;

    return Material(
      color: c.surface,
      borderRadius: AppRadii.rLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rLg,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rLg,
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      DateFormat.yMMMEd().format(point.day),
                      style: context.text.semibold16
                          .copyWith(color: c.textPrimary),
                    ),
                    if (note != null && note.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        note,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.regular13
                            .copyWith(color: c.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                '${Formatters.decimal(point.type.toDisplay(units, point.valueMetric))}'
                ' ${point.type.unitSuffix(units)}',
                style: context.text.numericMd.copyWith(color: c.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpacing.xl),
      decoration: BoxDecoration(
        color: c.danger.withValues(alpha: 0.12),
        borderRadius: AppRadii.rLg,
      ),
      child: Icon(HugeIcons.strokeRoundedDelete02, size: 20, color: c.danger),
    );
  }
}
