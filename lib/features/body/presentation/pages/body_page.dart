import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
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
import '../widgets/measurement_summary_card.dart';

/// The Body tab — bodyweight and circumference tracking with a trend chart.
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
        appBar: AppBar(title: const Text('Body')),
        floatingActionButton: BlocBuilder<BodyCubit, BodyState>(
          builder: (fabContext, state) => FloatingActionButton.extended(
            onPressed: () => showLogMeasurementSheet(
              fabContext,
              type: state.selectedType,
            ),
            backgroundColor: c.primary,
            foregroundColor: c.onPrimary,
            icon: const Icon(HugeIcons.strokeRoundedAdd01),
            label: Text('Log ${state.selectedType.label.toLowerCase()}'),
          ),
        ),
        body: BlocBuilder<BodyCubit, BodyState>(
          builder: (context, state) {
            if (state.isLoading && state.series.isEmpty) {
              return Center(child: CircularProgressIndicator(color: c.primary));
            }

            final units = context.units;
            final selected = state.selected;
            final entries = selected.points.reversed.toList();

            return RefreshIndicator(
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
                  for (var i = 0; i < MeasurementType.primary.length; i += 2)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: _summaryCard(
                                state,
                                MeasurementType.primary[i],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            if (i + 1 < MeasurementType.primary.length)
                              Expanded(
                                child: _summaryCard(
                                  state,
                                  MeasurementType.primary[i + 1],
                                ),
                              )
                            else
                              const Expanded(child: SizedBox()),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: AppSpacing.xs),
                  AppSegmentedControl<BodyRange>(
                    value: state.range,
                    onChanged: _cubit.setRange,
                    segments: [
                      for (final range in BodyRange.values)
                        AppSegment(value: range, label: range.label),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _TypePicker(
                    selected: state.selectedType,
                    onSelected: _cubit.selectType,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: AppRadii.rLg,
                      border: Border.all(color: c.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: selected.type.label,
                          subtitle: _trendSubtitle(selected, units),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        if (selected.isEmpty)
                          EmptyState(
                            compact: true,
                            icon: HugeIcons.strokeRoundedBodyWeight,
                            title: 'Nothing logged yet',
                            message: 'Add a '
                                '${selected.type.label.toLowerCase()} entry to '
                                'start the trend.',
                          )
                        else
                          MeasurementChart(
                            samples: [
                              for (final point in selected.points)
                                ChartSample(
                                  day: point.day,
                                  value: selected.type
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

  Widget _summaryCard(BodyState state, MeasurementType type) {
    return MeasurementSummaryCard(
      series: state.seriesFor(type),
      selected: state.selectedType == type,
      onTap: () => _cubit.selectType(type),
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

/// Horizontal picker across every tracked measurement, not just the primaries.
class _TypePicker extends StatelessWidget {
  const _TypePicker({required this.selected, required this.onSelected});

  final MeasurementType selected;
  final ValueChanged<MeasurementType> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: MeasurementType.values.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final type = MeasurementType.values[index];
          return ChoiceChip(
            selected: type == selected,
            onSelected: (_) => onSelected(type),
            label: Text(type.label),
          );
        },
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
