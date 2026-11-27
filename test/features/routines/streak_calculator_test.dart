import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/history/domain/history_models.dart';
import 'package:aiof/features/routines/domain/streak_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final testNow = DateTime(2026, 11, 14, 15, 30); // Saturday, Nov 14, 2026

  WorkoutHistoryEntry entryOn(DateTime date, {SessionStatus status = SessionStatus.completed}) {
    return WorkoutHistoryEntry(
      sessionId: 'session-${date.millisecondsSinceEpoch}',
      title: 'Workout',
      startedAt: date,
      status: status,
      exerciseCount: 3,
      completedSetCount: 9,
      totalVolumeKg: 1500,
      duration: const Duration(minutes: 45),
    );
  }

  group('StreakCalculator', () {
    test('empty entries returns empty StreakInfo', () {
      final streak = StreakCalculator.calculate(
        entries: const [],
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 0);
      expect(streak.totalActiveDays, 0);
      expect(streak.thisMonthActiveDays, 0);
      expect(streak.isStreakActive, false);
      expect(streak.workedOutToday, false);
      expect(streak.streakDays, isEmpty);
    });

    test('ignores discarded workouts for streaks', () {
      final entries = [
        entryOn(DateTime(2026, 11, 14, 9, 0), status: SessionStatus.discarded),
      ];
      final streak = StreakCalculator.calculate(
        entries: entries,
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 0);
      expect(streak.workedOutToday, false);
      expect(streak.isStreakActive, false);
    });

    test('single workout today gives 1-day active streak', () {
      final entries = [
        entryOn(DateTime(2026, 11, 14, 8, 0)),
      ];
      final streak = StreakCalculator.calculate(
        entries: entries,
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
      expect(streak.totalActiveDays, 1);
      expect(streak.workedOutToday, true);
      expect(streak.isStreakActive, true);
      expect(streak.streakDays, contains(DateTime(2026, 11, 14)));
    });

    test('single workout yesterday maintains active streak of 1', () {
      final entries = [
        entryOn(DateTime(2026, 11, 13, 18, 0)),
      ];
      final streak = StreakCalculator.calculate(
        entries: entries,
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 1);
      expect(streak.longestStreak, 1);
      expect(streak.workedOutToday, false);
      expect(streak.isStreakActive, true);
      expect(streak.streakDays, contains(DateTime(2026, 11, 13)));
    });

    test('workout 2 days ago without yesterday or today has 0 current streak', () {
      final entries = [
        entryOn(DateTime(2026, 11, 12, 18, 0)),
      ];
      final streak = StreakCalculator.calculate(
        entries: entries,
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 0);
      expect(streak.longestStreak, 1);
      expect(streak.totalActiveDays, 1);
      expect(streak.workedOutToday, false);
      expect(streak.isStreakActive, false);
      expect(streak.streakDays, isEmpty);
    });

    test('consecutive days ending today calculate correct streak', () {
      final entries = [
        entryOn(DateTime(2026, 11, 14, 10, 0)),
        entryOn(DateTime(2026, 11, 13, 10, 0)),
        entryOn(DateTime(2026, 11, 12, 10, 0)),
        entryOn(DateTime(2026, 11, 11, 10, 0)),
      ];
      final streak = StreakCalculator.calculate(
        entries: entries,
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 4);
      expect(streak.longestStreak, 4);
      expect(streak.totalActiveDays, 4);
      expect(streak.workedOutToday, true);
      expect(streak.isStreakActive, true);
      expect(streak.streakDays.length, 4);
    });

    test('consecutive days ending yesterday keep streak alive', () {
      final entries = [
        entryOn(DateTime(2026, 11, 13, 10, 0)),
        entryOn(DateTime(2026, 11, 12, 10, 0)),
        entryOn(DateTime(2026, 11, 11, 10, 0)),
      ];
      final streak = StreakCalculator.calculate(
        entries: entries,
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 3);
      expect(streak.longestStreak, 3);
      expect(streak.workedOutToday, false);
      expect(streak.isStreakActive, true);
    });

    test('multiple sessions on same day count as single day', () {
      final entries = [
        entryOn(DateTime(2026, 11, 14, 8, 0)),
        entryOn(DateTime(2026, 11, 14, 18, 0)),
      ];
      final streak = StreakCalculator.calculate(
        entries: entries,
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 1);
      expect(streak.totalActiveDays, 1);
    });

    test('longest streak tracks historical best', () {
      final entries = [
        // 5-day streak in October
        entryOn(DateTime(2026, 10, 1)),
        entryOn(DateTime(2026, 10, 2)),
        entryOn(DateTime(2026, 10, 3)),
        entryOn(DateTime(2026, 10, 4)),
        entryOn(DateTime(2026, 10, 5)),
        // 2-day streak in November (current)
        entryOn(DateTime(2026, 11, 13)),
        entryOn(DateTime(2026, 11, 14)),
      ];
      final streak = StreakCalculator.calculate(
        entries: entries,
        currentMonth: DateTime(2026, 11, 1),
        now: testNow,
      );

      expect(streak.currentStreak, 2);
      expect(streak.longestStreak, 5);
      expect(streak.totalActiveDays, 7);
      expect(streak.thisMonthActiveDays, 2);
    });
  });
}

