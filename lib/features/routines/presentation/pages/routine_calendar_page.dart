import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../history/domain/history_models.dart';
import '../../../workout/presentation/cubit/active_workout_cubit.dart';
import '../cubit/routine_calendar_cubit.dart';
import '../../domain/streak_models.dart';
import '../widgets/calendar_day_cell.dart';

/// The Workout Archive & Streak calendar page, reminiscent of an Instagram
/// Story archive calendar where all days are plotted and active workout days
/// stand out with streak tracking.
@RoutePage()
class RoutineCalendarPage extends StatefulWidget {
  const RoutineCalendarPage({super.key});

  @override
  State<RoutineCalendarPage> createState() => _RoutineCalendarPageState();
}

class _RoutineCalendarPageState extends State<RoutineCalendarPage> {
  final RoutineCalendarCubit _cubit = getIt<RoutineCalendarCubit>();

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

  void _openDetail(WorkoutHistoryEntry entry) {
    context.router.push(HistoryDetailRoute(sessionId: entry.sessionId));
  }

  Future<void> _startWorkout() async {
    await getIt<ActiveWorkoutCubit>().startQuickStart();
    if (mounted) context.router.push(const LiveWorkoutRoute());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Workout Archive'),
          actions: [
            TextButton.icon(
              onPressed: () => _cubit.jumpToToday(),
              icon: Icon(
                HugeIcons.strokeRoundedCalendar03,
                size: 18,
                color: c.primary,
              ),
              label: Text(
                'Today',
                style: context.text.semibold14.copyWith(color: c.primary),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: BlocBuilder<RoutineCalendarCubit, RoutineCalendarState>(
          builder: (context, state) {
            if (state.isLoading) {
              return Center(child: CircularProgressIndicator(color: c.primary));
            }

            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            final workoutsForSelected = state.selectedDateWorkouts;
            final isSelectedToday = state.selectedDate == today;

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                AppSpacing.huge,
              ),
              physics: const BouncingScrollPhysics(),
              children: [
                // 1. Streak Maintain Banner
                _StreakMaintainBanner(
                  streakInfo: state.streakInfo,
                ),
                const SizedBox(height: AppSpacing.lg),

                // 2. Month Calendar Card with all days plotted
                _CalendarCard(
                  selectedMonth: state.selectedMonth,
                  selectedDate: state.selectedDate,
                  sessionsByDay: state.sessionsByDay,
                  streakDays: state.streakInfo.streakDays,
                  today: today,
                  onPrevMonth: () => _cubit.changeMonth(-1),
                  onNextMonth: () => _cubit.changeMonth(1),
                  onSelectDate: _cubit.selectDate,
                ),
                const SizedBox(height: AppSpacing.xl),

                // 3. Selected Day Header
                _SelectedDayHeader(
                  selectedDate: state.selectedDate,
                  isToday: isSelectedToday,
                  workoutCount: workoutsForSelected.length,
                ),
                const SizedBox(height: AppSpacing.md),

                // 4. Workouts logged on that day or empty rest day state
                if (workoutsForSelected.isEmpty)
                  _RestDayCard(
                    isToday: isSelectedToday,
                    onStartWorkout: _startWorkout,
                  )
                else
                  for (final entry in workoutsForSelected)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: _CalendarWorkoutCard(
                        entry: entry,
                        onTap: () => _openDetail(entry),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The top streak header card designed to keep motivation high.
class _StreakMaintainBanner extends StatelessWidget {
  const _StreakMaintainBanner({required this.streakInfo});

  final StreakInfo streakInfo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasActiveStreak = streakInfo.isStreakActive && streakInfo.currentStreak > 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rXl,
        border: Border.all(
          color: hasActiveStreak
              ? c.accentPeach.withValues(alpha: 0.5)
              : c.border,
        ),
        boxShadow: hasActiveStreak
            ? [
                BoxShadow(
                  color: c.accentPeach.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (hasActiveStreak ? c.accentPeach : c.surfaceSunken)
                      .withValues(alpha: 0.2),
                  borderRadius: AppRadii.rMd,
                ),
                child: Icon(
                  HugeIcons.strokeRoundedFire,
                  size: 26,
                  color: hasActiveStreak ? c.accentPeach : c.textTertiary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${streakInfo.currentStreak}',
                          style: context.text.bold28.copyWith(
                            color: c.textPrimary,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          streakInfo.currentStreak == 1
                              ? 'Day Streak'
                              : 'Days Streak',
                          style: context.text.bold18.copyWith(
                            color: hasActiveStreak
                                ? c.accentPeach
                                : c.textSecondary,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      _streakStatusText(streakInfo),
                      style: context.text.regular13.copyWith(
                        color: hasActiveStreak
                            ? c.textPrimary
                            : c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _StreakStat(
                label: 'Best Streak',
                value: '${streakInfo.longestStreak}d',
                icon: HugeIcons.strokeRoundedMedal01,
              ),
              Container(
                width: 1,
                height: 28,
                color: c.border,
              ),
              _StreakStat(
                label: 'Active Days',
                value: '${streakInfo.totalActiveDays}d',
                icon: HugeIcons.strokeRoundedCalendar03,
              ),
              Container(
                width: 1,
                height: 28,
                color: c.border,
              ),
              _StreakStat(
                label: 'This Month',
                value: '${streakInfo.thisMonthActiveDays}d',
                icon: HugeIcons.strokeRoundedDumbbell01,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _streakStatusText(StreakInfo info) {
    if (info.workedOutToday) {
      return 'Streak locked for today! Great job! 🔥';
    } else if (info.isStreakActive && info.currentStreak > 0) {
      return 'Log a workout today to keep your streak going!';
    } else {
      return 'Complete a workout to ignite your streak!';
    }
  }
}

class _StreakStat extends StatelessWidget {
  const _StreakStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: c.textTertiary),
              const SizedBox(width: 4),
              Text(
                value,
                style: context.text.bold16.copyWith(color: c.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: context.text.regular11.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// The calendar card with month header, weekday labels, and plotted day cells.
class _CalendarCard extends StatelessWidget {
  const _CalendarCard({
    required this.selectedMonth,
    required this.selectedDate,
    required this.sessionsByDay,
    required this.streakDays,
    required this.today,
    required this.onPrevMonth,
    required this.onNextMonth,
    required this.onSelectDate,
  });

  final DateTime selectedMonth;
  final DateTime selectedDate;
  final Map<DateTime, List<WorkoutHistoryEntry>> sessionsByDay;
  final Set<DateTime> streakDays;
  final DateTime today;
  final VoidCallback onPrevMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onSelectDate;

  static final DateFormat _monthFormat = DateFormat('MMMM yyyy');
  static const _weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    // Number of days in current selected month
    final daysInMonth =
        DateTime(selectedMonth.year, selectedMonth.month + 1, 0).day;
    final firstDayWeekday =
        DateTime(selectedMonth.year, selectedMonth.month, 1).weekday; // 1 = Mon, 7 = Sun
    final leadingBlanks = firstDayWeekday - 1; // 0 for Mon, 6 for Sun

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rXl,
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          // Month navigation header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: onPrevMonth,
                icon: const Icon(HugeIcons.strokeRoundedArrowLeft01, size: 20),
                color: c.textPrimary,
                splashRadius: 20,
              ),
              Text(
                _monthFormat.format(selectedMonth),
                style: context.text.bold18.copyWith(color: c.textPrimary),
              ),
              IconButton(
                onPressed: onNextMonth,
                icon: const Icon(HugeIcons.strokeRoundedArrowRight01, size: 20),
                color: c.textPrimary,
                splashRadius: 20,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),

          // Weekday columns
          Row(
            children: [
              for (final label in _weekdayLabels)
                Expanded(
                  child: Center(
                    child: Text(
                      label,
                      style: context.text.semibold12.copyWith(
                        color: c.textTertiary,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),

          // Plotted Calendar Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: leadingBlanks + daysInMonth,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 4,
              crossAxisSpacing: 2,
              childAspectRatio: 0.95,
            ),
            itemBuilder: (context, index) {
              if (index < leadingBlanks) {
                return const SizedBox.shrink();
              }
              final dayNumber = index - leadingBlanks + 1;
              final date = DateTime(
                selectedMonth.year,
                selectedMonth.month,
                dayNumber,
              );
              final isToday = date == today;
              final isSelected = date == selectedDate;
              final sessions = sessionsByDay[date] ?? const [];
              final isPartOfStreak = streakDays.contains(date);

              return CalendarDayCell(
                date: date,
                isToday: isToday,
                isSelected: isSelected,
                sessions: sessions,
                isPartOfCurrentStreak: isPartOfStreak,
                onTap: () => onSelectDate(date),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SelectedDayHeader extends StatelessWidget {
  const _SelectedDayHeader({
    required this.selectedDate,
    required this.isToday,
    required this.workoutCount,
  });

  final DateTime selectedDate;
  final bool isToday;
  final int workoutCount;

  static final DateFormat _dateFormat = DateFormat('EEEE, d MMMM');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dateLabel = isToday
        ? 'Today · ${_dateFormat.format(selectedDate)}'
        : _dateFormat.format(selectedDate);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            dateLabel,
            style: context.text.bold16.copyWith(color: c.textPrimary),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xxs,
          ),
          decoration: BoxDecoration(
            color: workoutCount > 0
                ? c.primary.withValues(alpha: 0.12)
                : c.surfaceSunken,
            borderRadius: AppRadii.rPill,
          ),
          child: Text(
            workoutCount == 0
                ? 'Rest day'
                : workoutCount == 1
                    ? '1 workout'
                    : '$workoutCount workouts',
            style: context.text.semibold12.copyWith(
              color: workoutCount > 0 ? c.primary : c.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}

/// Card showing workout summary for a selected day in the calendar.
class _CalendarWorkoutCard extends StatelessWidget {
  const _CalendarWorkoutCard({
    required this.entry,
    required this.onTap,
  });

  final WorkoutHistoryEntry entry;
  final VoidCallback onTap;

  static final DateFormat _timeFormat = DateFormat('hh:mm a');

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final units = context.units;
    final discarded = entry.status == SessionStatus.discarded;

    return Material(
      color: c.surface,
      borderRadius: AppRadii.rLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rLg,
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.primary.withValues(alpha: 0.12),
                      borderRadius: AppRadii.rMd,
                    ),
                    child: Icon(
                      HugeIcons.strokeRoundedDumbbell01,
                      size: 20,
                      color: c.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          style: context.text.bold16
                              .copyWith(color: c.textPrimary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _timeFormat.format(entry.startedAt),
                          style: context.text.regular13
                              .copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    HugeIcons.strokeRoundedArrowRight01,
                    size: 18,
                    color: c.textTertiary,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  _WorkoutMetric(
                    label: 'Volume',
                    value: Formatters.weightWithUnit(
                      units,
                      entry.totalVolumeKg,
                      decimals: 0,
                    ),
                  ),
                  _WorkoutMetric(
                    label: 'Sets',
                    value: '${entry.completedSetCount}',
                  ),
                  _WorkoutMetric(
                    label: 'Duration',
                    value: Formatters.compactDuration(entry.duration),
                  ),
                ],
              ),
              if (discarded ||
                  entry.hasPersonalRecord ||
                  entry.topMuscles.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    if (discarded)
                      InfoPill(
                        label: 'Discarded',
                        color: c.danger,
                        background: c.danger.withValues(alpha: 0.12),
                      ),
                    if (entry.hasPersonalRecord)
                      InfoPill(
                        label: entry.prExerciseNames.length == 1
                            ? '1 PR'
                            : '${entry.prExerciseNames.length} PRs',
                        icon: HugeIcons.strokeRoundedMedal01,
                        color: c.warning,
                        background: c.warning.withValues(alpha: 0.14),
                      ),
                    for (final muscle in entry.topMuscles)
                      InfoPill(label: muscle.label),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkoutMetric extends StatelessWidget {
  const _WorkoutMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: context.text.bold15.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: context.text.regular11.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Card displayed when no workout was logged on the selected date.
class _RestDayCard extends StatelessWidget {
  const _RestDayCard({
    required this.isToday,
    required this.onStartWorkout,
  });

  final bool isToday;
  final VoidCallback onStartWorkout;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rLg,
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Icon(
            HugeIcons.strokeRoundedBed,
            size: 32,
            color: c.textTertiary,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            isToday ? 'Rest day or ready to train?' : 'Rest Day',
            style: context.text.bold16.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            isToday
                ? 'No workouts logged yet today. Jump into a session to keep your streak going!'
                : 'No workouts recorded for this day. Rest and recovery is part of the process.',
            textAlign: TextAlign.center,
            style: context.text.regular13.copyWith(color: c.textSecondary),
          ),
          if (isToday) ...[
            const SizedBox(height: AppSpacing.md),
            FilledButton.icon(
              onPressed: onStartWorkout,
              style: FilledButton.styleFrom(
                backgroundColor: c.primary,
                foregroundColor: c.onPrimary,
                shape: const RoundedRectangleBorder(borderRadius: AppRadii.rMd),
              ),
              icon: const Icon(HugeIcons.strokeRoundedFlash, size: 18),
              label: const Text('Start Quick Workout'),
            ),
          ],
        ],
      ),
    );
  }
}

