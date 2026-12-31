import 'package:equatable/equatable.dart';

import '../../../core/enums/enums.dart';
import '../../../core/domain/workout_history_entry.dart';

/// Represents streak statistics derived from completed workout sessions.
class StreakInfo extends Equatable {
  const StreakInfo({
    required this.currentStreak,
    required this.longestStreak,
    required this.totalActiveDays,
    required this.thisMonthActiveDays,
    required this.isStreakActive,
    required this.workedOutToday,
    required this.streakDays,
  });

  const StreakInfo.empty()
      : currentStreak = 0,
        longestStreak = 0,
        totalActiveDays = 0,
        thisMonthActiveDays = 0,
        isStreakActive = false,
        workedOutToday = false,
        streakDays = const {};

  /// Number of consecutive days in the active streak.
  final int currentStreak;

  /// All-time maximum consecutive days with completed workouts.
  final int longestStreak;

  /// Total unique calendar days with at least one completed workout.
  final int totalActiveDays;

  /// Number of active workout days in the currently viewed month.
  final int thisMonthActiveDays;

  /// True if the user worked out today or yesterday (meaning streak is alive).
  final bool isStreakActive;

  /// True if a completed workout was logged today.
  final bool workedOutToday;

  /// Dates (at midnight) that are part of the current streak.
  final Set<DateTime> streakDays;

  @override
  List<Object?> get props => [
        currentStreak,
        longestStreak,
        totalActiveDays,
        thisMonthActiveDays,
        isStreakActive,
        workedOutToday,
        streakDays,
      ];
}

/// Pure domain helper to compute streaks and active calendar days.
abstract final class StreakCalculator {
  /// Computes streak metrics over [entries].
  static StreakInfo calculate({
    required List<WorkoutHistoryEntry> entries,
    required DateTime currentMonth,
    DateTime? now,
  }) {
    final todayDt = now ?? DateTime.now();
    final today = DateTime(todayDt.year, todayDt.month, todayDt.day);
    final yesterday = DateTime(today.year, today.month, today.day - 1);

    // Only completed workouts count towards streaks.
    final completed = entries
        .where((e) => e.status == SessionStatus.completed)
        .toList();

    final daysSet = <DateTime>{};
    for (final e in completed) {
      daysSet.add(DateTime(e.startedAt.year, e.startedAt.month, e.startedAt.day));
    }

    if (daysSet.isEmpty) {
      return const StreakInfo.empty();
    }

    final workedOutToday = daysSet.contains(today);
    final workedOutYesterday = daysSet.contains(yesterday);
    final isStreakActive = workedOutToday || workedOutYesterday;

    // Calculate current streak
    var currentStreak = 0;
    final currentStreakDays = <DateTime>{};

    if (isStreakActive) {
      var checkDay = workedOutToday ? today : yesterday;
      while (daysSet.contains(checkDay)) {
        currentStreak++;
        currentStreakDays.add(checkDay);
        checkDay = DateTime(checkDay.year, checkDay.month, checkDay.day - 1);
      }
    }

    // Calculate longest streak
    final sortedDays = daysSet.toList()..sort((a, b) => a.compareTo(b));
    var maxStreak = 0;
    var runningStreak = 0;
    DateTime? prevDay;

    for (final day in sortedDays) {
      if (prevDay == null) {
        runningStreak = 1;
      } else {
        final expectedNext =
            DateTime(prevDay.year, prevDay.month, prevDay.day + 1);
        if (day.year == expectedNext.year &&
            day.month == expectedNext.month &&
            day.day == expectedNext.day) {
          runningStreak++;
        } else {
          runningStreak = 1;
        }
      }
      if (runningStreak > maxStreak) {
        maxStreak = runningStreak;
      }
      prevDay = day;
    }

    // Number of active days in the specified month
    final thisMonthActiveDays = daysSet
        .where((d) =>
            d.year == currentMonth.year && d.month == currentMonth.month)
        .length;

    return StreakInfo(
      currentStreak: currentStreak,
      longestStreak: maxStreak,
      totalActiveDays: daysSet.length,
      thisMonthActiveDays: thisMonthActiveDays,
      isStreakActive: isStreakActive,
      workedOutToday: workedOutToday,
      streakDays: currentStreakDays,
    );
  }
}

