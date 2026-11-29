import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/history_repository.dart';
import '../../domain/history_models.dart';
import '../widgets/history_stat_row.dart';

/// A read-only replay of one finished session: what was logged, set by set,
/// and which lifts set a record that day.
@RoutePage()
class HistoryDetailPage extends StatefulWidget {
  const HistoryDetailPage({super.key, required this.sessionId});

  final String sessionId;

  @override
  State<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<HistoryDetailPage> {
  late final Future<WorkoutHistoryDetail?> _detail =
      getIt<HistoryRepository>().loadDetail(widget.sessionId);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FutureBuilder<WorkoutHistoryDetail?>(
      future: _detail,
      builder: (context, snapshot) {
        final detail = snapshot.data;
        return Scaffold(
          appBar: AppBar(title: Text(detail?.entry.title ?? 'Workout')),
          body: switch (snapshot.connectionState) {
            ConnectionState.done when detail == null => const EmptyState(
                icon: HugeIcons.strokeRoundedInformationCircle,
                title: 'Workout not found',
                message: 'It may have been deleted from another screen.',
              ),
            ConnectionState.done => _DetailBody(detail: detail!),
            _ => Center(child: CircularProgressIndicator(color: c.primary)),
          },
        );
      },
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.detail});

  static final DateFormat _day = DateFormat('EEEE, d MMMM yyyy');
  static final DateFormat _clock = DateFormat('HH:mm');

  final WorkoutHistoryDetail detail;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final entry = detail.entry;
    final totalSets =
        detail.exercises.fold<int>(0, (sum, e) => sum + e.sets.length);
    final end = entry.completedAt;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.sm,
        AppSpacing.screen,
        AppSpacing.huge,
      ),
      physics: const BouncingScrollPhysics(),
      children: [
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
              Text(
                _day.format(entry.startedAt),
                style: context.text.semibold16.copyWith(color: c.textPrimary),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: [
                  Icon(HugeIcons.strokeRoundedClock01,
                      size: 15, color: c.textTertiary),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    end == null
                        ? _clock.format(entry.startedAt)
                        : '${_clock.format(entry.startedAt)} – ${_clock.format(end)}',
                    style:
                        context.text.regular13.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    '· ${Formatters.compactDuration(entry.duration)}',
                    style:
                        context.text.regular13.copyWith(color: c.textSecondary),
                  ),
                  if (entry.status == SessionStatus.discarded) ...[
                    const Spacer(),
                    InfoPill(
                      label: 'Discarded',
                      color: c.danger,
                      background: c.danger.withValues(alpha: 0.12),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              HistoryStatRow(
                emphasised: true,
                stats: [
                  HistoryStat(
                    value: Formatters.weightWithUnit(
                      context.units,
                      entry.totalVolumeKg,
                      decimals: 0,
                    ),
                    label: 'Volume',
                  ),
                  HistoryStat(
                    value: '${entry.completedSetCount}/$totalSets',
                    label: 'Sets',
                  ),
                  HistoryStat(
                    value: '${entry.exerciseCount}',
                    label: 'Exercises',
                  ),
                ],
              ),
            ],
          ),
        ),
        if (entry.hasPersonalRecord) ...[
          const SizedBox(height: AppSpacing.md),
          _PersonalRecordBanner(names: entry.prExerciseNames),
        ],
        const SizedBox(height: AppSpacing.xl),
        SectionHeader(
          title: 'Exercises',
          subtitle: '${entry.exerciseCount} · $totalSets sets',
        ),
        const SizedBox(height: AppSpacing.md),
        if (detail.exercises.isEmpty)
          const EmptyState(
            compact: true,
            icon: HugeIcons.strokeRoundedDumbbell01,
            title: 'Nothing was logged',
            message: 'This session was closed before any exercise was added.',
          )
        else
          for (final exercise in detail.exercises)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: _ExerciseCard(exercise: exercise),
            ),
      ],
    );
  }
}

class _PersonalRecordBanner extends StatelessWidget {
  const _PersonalRecordBanner({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.warning.withValues(alpha: 0.12),
        borderRadius: AppRadii.rLg,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(HugeIcons.strokeRoundedMedal01, size: 20, color: c.warning),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  names.length == 1
                      ? 'Personal record'
                      : '${names.length} personal records',
                  style: context.text.semibold13.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  names.join(' · '),
                  style:
                      context.text.regular13.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise});

  final HistoryExercise exercise;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final units = context.units;
    final best = exercise.bestSet;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rLg,
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: c.surfaceSunken,
                  borderRadius: AppRadii.rSm,
                ),
                child: Icon(
                  exercise.primaryMuscle.category.icon,
                  size: 20,
                  color: c.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          context.text.semibold16.copyWith(color: c.textPrimary),
                    ),
                    Text(
                      '${exercise.primaryMuscle.label}  ·  ${exercise.equipment.label}',
                      style: context.text.medium12
                          .copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              if (exercise.isPersonalRecord)
                InfoPill(
                  label: 'PR',
                  icon: HugeIcons.strokeRoundedMedal01,
                  color: c.warning,
                  background: c.warning.withValues(alpha: 0.14),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < exercise.sets.length; i++)
            _SetRow(
              position: i + 1,
              set: exercise.sets[i],
              tracking: exercise.tracking,
            ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Text(
                '${exercise.completedSetCount}/${exercise.sets.length} sets',
                style: context.text.medium12.copyWith(color: c.textTertiary),
              ),
              if (best != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '· Best ${Formatters.setValue(
                    units,
                    exercise.tracking,
                    weightKg: best.weightKg,
                    reps: best.reps,
                    seconds: best.seconds,
                  )}',
                  style: context.text.medium12.copyWith(color: c.textTertiary),
                ),
              ],
              const Spacer(),
              Text(
                Formatters.setTotal(
                  units,
                  exercise.tracking,
                  volumeKg: exercise.volumeKg,
                  reps: exercise.totalReps,
                  seconds: exercise.totalSeconds,
                ),
                style: context.text.medium12.copyWith(color: c.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    required this.position,
    required this.set,
    required this.tracking,
  });

  final int position;
  final HistorySet set;
  final TrackingType tracking;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final units = context.units;
    final type = set.setType;
    final isWorking = type.badge == null;
    final done = set.isCompleted;

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: done ? c.surfaceSunken : Colors.transparent,
        borderRadius: AppRadii.rSm,
        border: done ? null : Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isWorking
                  ? c.surface
                  : type.color(c).withValues(alpha: 0.16),
              borderRadius: AppRadii.rSm,
            ),
            alignment: Alignment.center,
            child: Text(
              type.badge ?? '$position',
              style: context.text.numericMd.copyWith(
                color: isWorking ? c.textSecondary : type.color(c),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              Formatters.setValue(
                units,
                tracking,
                weightKg: set.weightKg,
                reps: set.reps,
                seconds: set.seconds,
              ),
              style: context.text.numericMd.copyWith(
                color: done ? c.textPrimary : c.textTertiary,
              ),
            ),
          ),
          // Per-set volume is only meaningful with weight on the bar; for a
          // hold or a bodyweight set the row's value already says everything.
          if (done && tracking.hasWeight)
            Text(
              Formatters.weightWithUnit(units, set.volumeKg, decimals: 0),
              style: context.text.medium12.copyWith(color: c.textTertiary),
            )
          else if (!done)
            Text(
              'Skipped',
              style: context.text.medium12.copyWith(color: c.textTertiary),
            ),
        ],
      ),
    );
  }
}
