import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/domain/workout_history_entry.dart';

/// A single day cell in the workout archive calendar, styled with an
/// Instagram story archive circular aesthetic for active workout days.
class CalendarDayCell extends StatelessWidget {
  const CalendarDayCell({
    super.key,
    required this.date,
    required this.isToday,
    required this.isSelected,
    required this.sessions,
    required this.isPartOfCurrentStreak,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final bool isSelected;
  final List<WorkoutHistoryEntry> sessions;
  final bool isPartOfCurrentStreak;
  final VoidCallback onTap;

  bool get hasWorkouts => sessions.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 44,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: AppRadii.rMd,
            color: isSelected
                ? c.primary.withValues(alpha: 0.12)
                : Colors.transparent,
            border: isSelected
                ? Border.all(color: c.primary, width: 1.5)
                : isToday
                    ? Border.all(color: c.borderStrong, width: 1)
                    : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (hasWorkouts)
                _StoryArchiveRing(
                  date: date,
                  sessionCount: sessions.length,
                  isPartOfCurrentStreak: isPartOfCurrentStreak,
                )
              else
                _PlainDayNumber(
                  date: date,
                  isToday: isToday,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Instagram story archive ring aesthetic: a glowing / colored circular container
/// with the day number and workout/streak indicator.
class _StoryArchiveRing extends StatelessWidget {
  const _StoryArchiveRing({
    required this.date,
    required this.sessionCount,
    required this.isPartOfCurrentStreak,
  });

  final DateTime date;
  final int sessionCount;
  final bool isPartOfCurrentStreak;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Gradient border effect reminiscent of story archive highlights
            gradient: SweepGradient(
              colors: isPartOfCurrentStreak
                  ? [
                      c.accentPeach,
                      c.primary,
                      c.accentPeach,
                      c.primary,
                    ]
                  : [
                      c.primary,
                      c.primary.withValues(alpha: 0.7),
                      c.primary,
                    ],
            ),
            boxShadow: [
              BoxShadow(
                color: (isPartOfCurrentStreak ? c.accentPeach : c.primary)
                    .withValues(alpha: 0.22),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.all(2), // Ring thickness
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.surface,
            ),
            alignment: Alignment.center,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${date.day}',
                  style: context.text.bold14.copyWith(
                    color: c.textPrimary,
                    height: 1.1,
                  ),
                ),
                Icon(
                  isPartOfCurrentStreak
                      ? HugeIcons.strokeRoundedFire
                      : HugeIcons.strokeRoundedDumbbell01,
                  size: 9,
                  color: isPartOfCurrentStreak ? c.accentPeach : c.primary,
                ),
              ],
            ),
          ),
        ),
        // If more than 1 workout was completed on this day, show a small badge
        if (sessionCount > 1)
          Positioned(
            top: -2,
            right: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
              decoration: BoxDecoration(
                color: c.primary,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: c.surface, width: 1.5),
              ),
              child: Text(
                '$sessionCount',
                style: context.text.regular11.copyWith(
                  color: c.onPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 8,
                  height: 1,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _PlainDayNumber extends StatelessWidget {
  const _PlainDayNumber({
    required this.date,
    required this.isToday,
  });

  final DateTime date;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    final isFuture = date.isAfter(DateTime(now.year, now.month, now.day));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${date.day}',
          style: context.text.regular14.copyWith(
            color: isToday
                ? c.primary
                : isFuture
                    ? c.textTertiary.withValues(alpha: 0.5)
                    : c.textSecondary,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        if (isToday)
          Container(
            margin: const EdgeInsets.only(top: 2),
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.primary,
            ),
          )
        else
          const SizedBox(height: 6),
      ],
    );
  }
}

