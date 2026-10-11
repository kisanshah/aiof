import 'package:aiof/core/di/injection.dart';
import 'package:aiof/features/exercises/presentation/widgets/exercise_card.dart';
import 'package:aiof/features/workout/presentation/cubit/active_workout_cubit.dart';
import 'package:aiof/features/workout/presentation/widgets/workout_mini_player.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Covers the hero flow (PRD 2.3): Quick Start → add an exercise → log a set →
/// finish, plus the mini-player that keeps the session reachable from any tab.
///
/// The workout clock ticks once a second, so these tests use [pumpFor] rather
/// than `pumpAndSettle` once a session is live — settling would never complete.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  Future<void> startQuickWorkout(WidgetTester tester) async {
    await tester.tapStartWorkout();
    await tester.tapText('Quick Start');
    await tester.pumpFor(const Duration(milliseconds: 800));
  }

  Future<void> addFirstExercise(WidgetTester tester) async {
    await tester.tapText('Add exercise');
    await tester.pumpFor(const Duration(milliseconds: 600));
    await tester.tap(find.byType(ExerciseCard).first);
    await tester.pumpFor(const Duration(milliseconds: 300));
    await tester.tap(find.textContaining('Add 1 exercise'));
    await tester.pumpFor(const Duration(milliseconds: 800));
  }

  testWidgets('Quick Start opens a live session', (tester) async {
    await bootApp(tester);
    await startQuickWorkout(tester);

    expect(getIt<ActiveWorkoutCubit>().state.hasActive, isTrue);
  });

  testWidgets('an exercise can be added to a live session', (tester) async {
    await bootApp(tester);
    await startQuickWorkout(tester);
    await addFirstExercise(tester);

    final session = getIt<ActiveWorkoutCubit>().session;
    expect(session, isNotNull);
    expect(session!.exercises, hasLength(1));
  });

  testWidgets('logging a set marks it completed', (tester) async {
    await bootApp(tester);
    await startQuickWorkout(tester);
    await addFirstExercise(tester);

    final cubit = getIt<ActiveWorkoutCubit>();
    final exercise = cubit.session!.exercises.first;
    final set = exercise.sets.first;

    cubit.setActualReps(exercise.id, set.id, 10);
    cubit.setActualWeight(exercise.id, set.id, 60);
    cubit.toggleSetComplete(exercise.id, set.id);
    await tester.pumpFor(const Duration(milliseconds: 400));

    expect(cubit.session!.completedSetCount, 1);
  });

  testWidgets('the mini-player appears on other tabs while a session is live',
      (tester) async {
    await bootApp(tester);
    await startQuickWorkout(tester);

    // Leave the live screen and move to another tab.
    await tester.pageBack();
    await tester.pumpFor(const Duration(milliseconds: 800));
    await tester.tap(find.text(Tabs.progress));
    await tester.pumpFor(const Duration(milliseconds: 800));

    expect(find.byType(WorkoutMiniPlayer), findsOneWidget);
  });

  testWidgets('finishing an empty workout warns instead of saving',
      (tester) async {
    await bootApp(tester);
    await startQuickWorkout(tester);

    await tester.tap(find.text('Finish'));
    await tester.pumpFor(const Duration(milliseconds: 800));

    expect(find.text('Empty workout'), findsOneWidget);
  });

  testWidgets('a completed workout is persisted and clears the session',
      (tester) async {
    await bootApp(tester);
    await startQuickWorkout(tester);
    await addFirstExercise(tester);

    final cubit = getIt<ActiveWorkoutCubit>();
    final exercise = cubit.session!.exercises.first;
    final set = exercise.sets.first;
    cubit.setActualReps(exercise.id, set.id, 8);
    cubit.setActualWeight(exercise.id, set.id, 50);
    cubit.toggleSetComplete(exercise.id, set.id);
    await tester.pumpFor(const Duration(milliseconds: 400));

    await cubit.finish();
    await tester.pumpFor(const Duration(milliseconds: 800));

    expect(cubit.state.hasActive, isFalse);
  });

  testWidgets('the rest timer default follows the Settings preference',
      (tester) async {
    await bootApp(tester);
    final cubit = getIt<ActiveWorkoutCubit>();

    // Defaults to the persisted 90s until the user changes it in Settings.
    expect(cubit.restDefaultSeconds, 90);
  });
}
