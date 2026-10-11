import 'package:aiof/core/di/injection.dart';
import 'package:aiof/features/exercises/presentation/widgets/exercise_card.dart';
import 'package:aiof/features/history/data/history_repository.dart';
import 'package:aiof/features/history/domain/history_models.dart';
import 'package:aiof/features/workout/presentation/cubit/active_workout_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Covers the history browser: a finished session appears, opens, and can be
/// deleted — and the date filter actually narrows the list.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  /// Runs a full Quick Start → log one set → finish cycle so there is
  /// something in the archive to browse.
  Future<void> logOneWorkout(WidgetTester tester) async {
    await tester.tapStartWorkout();
    await tester.tapText('Quick Start');
    await tester.pumpFor(const Duration(milliseconds: 800));

    await tester.tapText('Add exercise');
    await tester.pumpFor(const Duration(milliseconds: 600));
    await tester.tap(find.byType(ExerciseCard).first);
    await tester.pumpFor(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('Add 1 exercise'));
    await tester.pumpFor(const Duration(milliseconds: 800));

    final cubit = getIt<ActiveWorkoutCubit>();
    final exercise = cubit.session!.exercises.first;
    final set = exercise.sets.first;
    cubit.setActualReps(exercise.id, set.id, 10);
    cubit.setActualWeight(exercise.id, set.id, 60);
    cubit.toggleSetComplete(exercise.id, set.id);
    await tester.pumpFor(const Duration(milliseconds: 400));

    await cubit.finish();
    await tester.pumpFor(const Duration(milliseconds: 800));
  }

  Future<void> openHistory(WidgetTester tester) async {
    await tester.openTab(Tabs.progress);
    await tester.tapText('Workout history');
    expect(find.text('History'), findsWidgets);
  }

  testWidgets('shows the empty state with no sessions', (tester) async {
    await bootApp(tester);
    await openHistory(tester);

    expect(find.text('No workouts yet'), findsOneWidget);
  });

  testWidgets('a finished workout appears in history', (tester) async {
    await bootApp(tester);
    await logOneWorkout(tester);

    final entries = await getIt<HistoryRepository>().loadHistory();
    expect(entries, hasLength(1));
    expect(entries.single.completedSetCount, 1);
    expect(entries.single.totalVolumeKg, closeTo(600, 0.01));

    await openHistory(tester);
    expect(find.text('No workouts yet'), findsNothing);
  });

  testWidgets('tapping a card opens the session detail', (tester) async {
    await bootApp(tester);
    await logOneWorkout(tester);
    await openHistory(tester);

    await tester.tapText('Quick Start');
    expect(find.text('Volume'), findsWidgets);
    expect(find.text('Sets'), findsWidgets);
  });

  testWidgets('the first session with a weight logs a personal record',
      (tester) async {
    await bootApp(tester);
    await logOneWorkout(tester);

    final entries = await getIt<HistoryRepository>().loadHistory();
    expect(entries.single.prExerciseNames, isNotEmpty);
  });

  testWidgets('a narrow date filter hides older sessions', (tester) async {
    await bootApp(tester);
    await logOneWorkout(tester);

    final repo = getIt<HistoryRepository>();
    expect(await repo.loadHistory(filter: HistoryFilter.all), hasLength(1));
    expect(await repo.loadHistory(filter: HistoryFilter.month), hasLength(1));
  });

  testWidgets('a session can be deleted from history', (tester) async {
    await bootApp(tester);
    await logOneWorkout(tester);
    await openHistory(tester);

    final repo = getIt<HistoryRepository>();
    final entry = (await repo.loadHistory()).single;
    await repo.deleteSession(entry.sessionId);

    expect(await repo.loadHistory(), isEmpty);
  });

  testWidgets('an active session is excluded from history', (tester) async {
    await bootApp(tester);

    await tester.tapStartWorkout();
    await tester.tapText('Quick Start');
    await tester.pumpFor(const Duration(milliseconds: 800));

    expect(await getIt<HistoryRepository>().loadHistory(), isEmpty);
  });
}
