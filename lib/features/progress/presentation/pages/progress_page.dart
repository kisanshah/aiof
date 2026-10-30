import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../analytics/domain/analytics_models.dart';
import '../../../analytics/presentation/cubit/analytics_cubit.dart';
import '../../../analytics/presentation/widgets/consistency_grid.dart';
import '../../../analytics/presentation/widgets/muscle_heatmap.dart';
import '../../../analytics/presentation/widgets/one_rm_list.dart';
import '../../../analytics/presentation/widgets/volume_breakdown.dart';

/// The Progress tab — muscle heatmap, volume, 1RM and the consistency grid.
@RoutePage()
class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  final AnalyticsCubit _cubit = getIt<AnalyticsCubit>();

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

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Progress'),
          actions: [
            IconButton(
              onPressed: () => context.router.push(const SettingsRoute()),
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
        ),
        body: BlocBuilder<AnalyticsCubit, AnalyticsState>(
          builder: (context, state) {
            final data = state.data;
            return RefreshIndicator(
              color: c.primary,
              onRefresh: () => _cubit.load(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, AppSpacing.huge),
                physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics()),
                children: [
                  AppSegmentedControl<AnalyticsRange>(
                    value: state.range,
                    onChanged: _cubit.setRange,
                    segments: const [
                      AppSegment(value: AnalyticsRange.week, label: '7D'),
                      AppSegment(value: AnalyticsRange.month, label: '30D'),
                      AppSegment(value: AnalyticsRange.quarter, label: '3M'),
                      AppSegment(value: AnalyticsRange.all, label: 'All'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _SummaryRow(data: data),
                  const SizedBox(height: AppSpacing.lg),
                  const _ExploreGroup(),
                  const SizedBox(height: AppSpacing.lg),
                  if (data.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                      child: _EmptyHint(),
                    ),
                  _Section(
                    title: 'Muscle activation',
                    subtitle: 'Tap a muscle for details',
                    child: MuscleHeatmap(data: data),
                  ),
                  _Section(
                    title: 'Volume by muscle',
                    child: VolumeBreakdown(volumeByCategory: data.volumeByCategory),
                  ),
                  _Section(
                    title: 'Estimated 1RM',
                    subtitle: 'Brzycki formula',
                    child: OneRmList(oneRms: data.oneRms),
                  ),
                  _Section(
                    title: 'Consistency',
                    subtitle:
                        '${state.activeDays.length} active day${state.activeDays.length == 1 ? '' : 's'} · last 12 months',
                    child: ConsistencyGrid(activeDays: state.activeDays),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Entry points to the two record-keeping screens. They live here rather than
/// as their own tabs because they are reviewed occasionally, not mid-workout.
class _ExploreGroup extends StatelessWidget {
  const _ExploreGroup();

  @override
  Widget build(BuildContext context) {
    return AppTileGroup(
      children: [
        AppListTile(
          title: 'Workout history',
          subtitle: 'Every session you have logged',
          icon: HugeIcons.strokeRoundedTime04,
          onTap: () => context.router.push(const HistoryRoute()),
        ),
        AppListTile(
          title: 'Body measurements',
          subtitle: 'Bodyweight and circumference trends',
          icon: HugeIcons.strokeRoundedWeightScale01,
          onTap: () => context.router.push(const BodyRoute()),
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.data});
  final AnalyticsData data;

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat.decimalPattern();
    final units = context.units;
    final c = context.colors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SummaryTile(
          value: '${data.workoutDays}',
          label: 'Workout days',
          color: c.primary,
          onColor: c.onPrimary,
        ),
        const SizedBox(width: AppSpacing.md),
        _SummaryTile(
          value: fmt.format(units.toDisplayWeight(data.totalVolume).round()),
          label: 'Volume (${units.weightUnit})',
          color: c.accentBlue,
          onColor: c.textPrimary,
        ),
        const SizedBox(width: AppSpacing.md),
        _SummaryTile(
          value: '${data.totalSets}',
          label: 'Sets',
          color: c.accentPeach,
          onColor: c.textPrimary,
        ),
      ],
    );
  }
}

/// A pastel (or dark ink) stat tile: small label over a large value, no border.
class _SummaryTile extends StatelessWidget {
  const _SummaryTile({
    required this.value,
    required this.label,
    required this.color,
    required this.onColor,
  });
  final String value;
  final String label;
  final Color color;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        height: 104,
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: color,
          borderRadius: AppRadii.rLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.text.medium12.copyWith(
                color: onColor.withValues(alpha: 0.7),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(value,
                  style: context.text.numericLg.copyWith(color: onColor)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child, this.subtitle});
  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: AppRadii.rXl,
          boxShadow: AppElevation.level1(c, dark: context.isDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(title: title, subtitle: subtitle),
            const SizedBox(height: AppSpacing.lg),
            child,
          ],
        ),
      ),
    );
  }
}

class _EmptyHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.primarySoft,
        borderRadius: AppRadii.rLg,
      ),
      child: Row(
        children: [
          Icon(HugeIcons.strokeRoundedInformationCircle, size: 20, color: c.onPrimarySoft),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'Complete a workout to start filling in your stats.',
              style: context.text.regular13.copyWith(color: c.onPrimarySoft),
            ),
          ),
        ],
      ),
    );
  }
}
