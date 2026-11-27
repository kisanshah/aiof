import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/history/data/history_repository.dart';
import 'package:aiof/features/history/domain/history_models.dart';
import 'package:aiof/features/routines/presentation/cubit/routine_calendar_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockHistoryRepository extends Mock implements HistoryRepository {}

void main() {
  late MockHistoryRepository mockRepo;
  late RoutineCalendarCubit cubit;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final yesterday = DateTime(today.year, today.month, today.day - 1);

  final testEntries = [
    WorkoutHistoryEntry(
      sessionId: 's1',
      title: 'Chest & Triceps',
      startedAt: DateTime(today.year, today.month, today.day, 10, 0),
      status: SessionStatus.completed,
      exerciseCount: 4,
      completedSetCount: 12,
      totalVolumeKg: 2400,
      duration: const Duration(minutes: 50),
      topMuscles: const [Muscle.chest, Muscle.triceps],
    ),
    WorkoutHistoryEntry(
      sessionId: 's2',
      title: 'Leg Day',
      startedAt: DateTime(yesterday.year, yesterday.month, yesterday.day, 18, 0),
      status: SessionStatus.completed,
      exerciseCount: 3,
      completedSetCount: 9,
      totalVolumeKg: 3000,
      duration: const Duration(minutes: 45),
      topMuscles: const [Muscle.quads],
    ),
  ];

  setUp(() {
    mockRepo = MockHistoryRepository();
    when(() => mockRepo.loadHistory(filter: HistoryFilter.all))
        .thenAnswer((_) async => testEntries);
    cubit = RoutineCalendarCubit(mockRepo);
  });

  tearDown(() {
    cubit.close();
  });

  group('RoutineCalendarCubit', () {
    test('initial state has today as selected and loading true', () {
      expect(cubit.state.isLoading, true);
      expect(cubit.state.selectedDate, today);
      expect(cubit.state.selectedMonth, DateTime(now.year, now.month, 1));
    });

    test('load populates sessions, groups by date, and computes streak', () async {
      await cubit.load();

      expect(cubit.state.isLoading, false);
      expect(cubit.state.allSessions.length, 2);
      expect(cubit.state.sessionsByDay.containsKey(today), true);
      expect(cubit.state.sessionsByDay.containsKey(yesterday), true);
      expect(cubit.state.selectedDateWorkouts.length, 1);
      expect(cubit.state.selectedDateWorkouts.first.title, 'Chest & Triceps');
      expect(cubit.state.streakInfo.currentStreak, 2);
      expect(cubit.state.streakInfo.workedOutToday, true);
    });

    test('selectDate updates selectedDate and returns matching workouts', () async {
      await cubit.load();

      cubit.selectDate(yesterday);
      expect(cubit.state.selectedDate, yesterday);
      expect(cubit.state.selectedDateWorkouts.length, 1);
      expect(cubit.state.selectedDateWorkouts.first.title, 'Leg Day');

      final emptyDay = DateTime(today.year, today.month, today.day - 5);
      cubit.selectDate(emptyDay);
      expect(cubit.state.selectedDateWorkouts, isEmpty);
    });

    test('changeMonth shifts the viewed month forward and backward', () async {
      await cubit.load();

      final currentMonth = cubit.state.selectedMonth;
      cubit.changeMonth(1);
      expect(
        cubit.state.selectedMonth,
        DateTime(currentMonth.year, currentMonth.month + 1, 1),
      );

      cubit.changeMonth(-2);
      expect(
        cubit.state.selectedMonth,
        DateTime(currentMonth.year, currentMonth.month - 1, 1),
      );
    });

    test('jumpToToday resets month and date to current date', () async {
      await cubit.load();

      cubit.changeMonth(3);
      cubit.selectDate(DateTime(2025, 1, 1));

      cubit.jumpToToday();
      expect(cubit.state.selectedMonth, DateTime(now.year, now.month, 1));
      expect(cubit.state.selectedDate, today);
    });
  });
}

