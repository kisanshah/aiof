import 'package:aiof/core/di/injection.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/history/data/history_repository.dart';
import 'package:aiof/features/history/domain/history_models.dart';
import 'package:aiof/features/routines/presentation/cubit/routine_calendar_cubit.dart';
import 'package:aiof/features/routines/presentation/pages/routine_calendar_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/test_helpers.dart';

class MockHistoryRepository extends Mock implements HistoryRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockHistoryRepository mockHistoryRepo;

  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);

  final testSession = WorkoutHistoryEntry(
    sessionId: 'session-1',
    title: 'Morning Upper Body',
    startedAt: DateTime(today.year, today.month, today.day, 9, 30),
    status: SessionStatus.completed,
    exerciseCount: 4,
    completedSetCount: 12,
    totalVolumeKg: 3200,
    duration: const Duration(minutes: 55),
    topMuscles: const [Muscle.chest, Muscle.frontDelts],
    prExerciseNames: const ['Incline Dumbbell Press'],
  );

  setUp(() {
    mockHistoryRepo = MockHistoryRepository();

    when(() => mockHistoryRepo.loadHistory(filter: HistoryFilter.all))
        .thenAnswer((_) async => [testSession]);

    getIt
      ..registerFactory<HistoryRepository>(() => mockHistoryRepo)
      ..registerFactory<RoutineCalendarCubit>(() => RoutineCalendarCubit(mockHistoryRepo));
  });

  tearDown(() async {
    await getIt.reset();
  });

  testWidgets('RoutineCalendarPage renders streak banner, calendar grid, and workout for today', (tester) async {
    await tester.pumpWidget(testHarness(const RoutineCalendarPage()));
    await tester.pumpAndSettle();

    // Verify AppBar
    expect(find.text('Workout Archive'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);

    // Verify Streak Banner
    expect(find.text('1'), findsWidgets); // 1 Day Streak
    expect(find.text('Day Streak'), findsOneWidget);
    expect(find.text('Best Streak'), findsOneWidget);
    expect(find.text('Active Days'), findsOneWidget);
    expect(find.text('This Month'), findsOneWidget);

    // Verify Weekdays
    expect(find.text('M'), findsWidgets);
    expect(find.text('W'), findsWidgets);
    expect(find.text('F'), findsWidgets);

    // Scroll down to reveal today's workout card if below viewport
    await tester.scrollUntilVisible(
      find.text('Morning Upper Body'),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    // Verify Today's workout plotted and displayed
    expect(find.text('Morning Upper Body'), findsOneWidget);
    expect(find.text('Chest'), findsOneWidget);
    expect(find.text('1 PR'), findsOneWidget);
  });
}

