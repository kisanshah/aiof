import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/routines/data/template_repository.dart';
import 'package:aiof/features/routines/domain/template_models.dart';
import 'package:aiof/features/workout/data/workout_repository.dart';
import 'package:aiof/features/workout/domain/active_models.dart';
import 'package:aiof/features/workout/presentation/cubit/active_workout_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

class MockWorkoutRepository extends Mock implements WorkoutRepository {}

class _FakeSession extends Fake implements ActiveSession {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized(); // HapticFeedback needs a binding
  const uuid = Uuid();

  group('engine (real repository over in-memory db)', () {
    late AppDatabase db;
    late WorkoutRepository repo;
    late TemplateRepository templateRepo;

    setUp(() async {
      db = await seededTestDb();
      templateRepo = TemplateRepository(
          db.templateDao, db.exerciseDao, uuid, FakeNotificationService());
      repo = WorkoutRepository(db.sessionDao, db.templateDao, db.exerciseDao, uuid);
    });
    tearDown(() => db.close());

    Future<String> makeTemplate({List<String> names = const ['Barbell Bench Press']}) async {
      final all = await db.exerciseDao.watchAll().first;
      final draft = templateRepo.newDraft()..title = 'Push';
      for (final n in names) {
        draft.exercises.add(TemplateExerciseDraft(
          id: templateRepo.newId(),
          exercise: all.firstWhere((e) => e.name == n),
          sets: [
            TemplateSetDraft(id: templateRepo.newId(), setType: SetType.working, targetReps: 8, targetWeight: 80),
            TemplateSetDraft(id: templateRepo.newId(), setType: SetType.working, targetReps: 8, targetWeight: 80),
          ],
        ));
      }
      await templateRepo.saveDraft(draft);
      return draft.id;
    }

    test('startFromTemplate attaches an active session', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.startFromTemplate(await makeTemplate());
      expect(cubit.state.hasActive, true);
      expect(cubit.session!.exercises.single.sets.length, 2);
    });

    test('toggleSetComplete commits ghost targets and computes volume', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.startFromTemplate(await makeTemplate());
      final ex = cubit.session!.exercises.single;
      final set = ex.sets.first;

      cubit.toggleSetComplete(ex.id, set.id);

      expect(set.isCompleted, true);
      expect(set.actualWeight, 80); // committed from the plan (ghost text)
      expect(set.actualReps, 8);
      expect(set.completedAt, isNotNull);
      expect(cubit.session!.totalVolume, 640); // 80 * 8
    });

    test('typed actuals override the ghost target', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.startFromTemplate(await makeTemplate());
      final ex = cubit.session!.exercises.single;
      final set = ex.sets.first;

      cubit.setActualWeight(ex.id, set.id, 100);
      cubit.setActualReps(ex.id, set.id, 5);
      cubit.toggleSetComplete(ex.id, set.id);

      expect(set.actualWeight, 100);
      expect(cubit.session!.totalVolume, 500);
    });

    test('toggling a completed set un-completes it', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.startFromTemplate(await makeTemplate());
      final ex = cubit.session!.exercises.single;
      final set = ex.sets.first;
      cubit.toggleSetComplete(ex.id, set.id);
      cubit.toggleSetComplete(ex.id, set.id);
      expect(set.isCompleted, false);
      expect(set.completedAt, isNull);
    });

    test('addSet and removeSet mutate the exercise', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.startFromTemplate(await makeTemplate());
      final ex = cubit.session!.exercises.single;
      final before = ex.sets.length;
      cubit.addSet(ex.id);
      expect(ex.sets.length, before + 1);
      cubit.removeSet(ex.id, ex.sets.last.id);
      expect(ex.sets.length, before);
    });

    test('substituteExercise swaps identity but keeps sets', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.startFromTemplate(await makeTemplate());
      final ex = cubit.session!.exercises.single;
      final setCount = ex.sets.length;
      final squat =
          (await db.exerciseDao.watchAll().first).firstWhere((e) => e.name == 'Back Squat');

      cubit.substituteExercise(ex.id, squat);

      expect(ex.name, 'Back Squat');
      expect(ex.sourceExerciseId, squat.id);
      expect(ex.sets.length, setCount);
    });

    test('reorderExercises changes order', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.startFromTemplate(
          await makeTemplate(names: ['Barbell Bench Press', 'Back Squat']));
      final firstId = cubit.session!.exercises.first.id;
      cubit.reorderExercises(0, 2); // move first to end
      expect(cubit.session!.exercises.last.id, firstId);
    });


    test('restore surfaces a stale session that has completed sets', () async {
      final session = await repo.startQuickStart();
      session.exercises.add(ActiveExercise(
        id: uuid.v4(),
        name: 'X',
        primaryMuscle: Muscle.chest,
        equipment: Equipment.barbell,
        sets: [ActiveSet(id: uuid.v4(), isCompleted: true, completedAt: 1)],
      ));
      session.startedAt = DateTime.now().millisecondsSinceEpoch -
          const Duration(hours: 13).inMilliseconds;
      await repo.persist(session);

      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.restore();

      expect(cubit.state.hasActive, false);
      expect(cubit.state.staleSession, isNotNull);
    });

    test('restore silently discards a stale session with no completed sets', () async {
      final session = await repo.startQuickStart();
      session.startedAt = DateTime.now().millisecondsSinceEpoch -
          const Duration(hours: 13).inMilliseconds;
      await repo.persist(session);

      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.restore();

      expect(cubit.state.staleSession, isNull);
      expect(cubit.state.hasActive, false);
      expect(await repo.restoreActive(), isNull); // was discarded
    });

    group('set timer', () {
      /// A timed exercise added live, which is how a plank reaches a session
      /// that didn't plan for one.
      Future<(ActiveWorkoutCubit, ActiveExercise)> timedSession({
        int? targetSeconds,
      }) async {
        final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
        addTearDown(cubit.close);
        await cubit.startQuickStart();
        final plank = (await db.exerciseDao.watchAll().first)
            .firstWhere((e) => e.tracking == TrackingType.timed);
        cubit.addExercises([plank]);
        final exercise = cubit.session!.exercises.single;
        exercise.sets.single.targetSeconds = targetSeconds;
        return (cubit, exercise);
      }

      test('records the hold on stop without completing the set', () async {
        final (cubit, exercise) = await timedSession();
        final set = exercise.sets.single;

        cubit.startSetTimer(exercise.id, set.id);
        expect(cubit.setTimer.value, isNotNull);

        await Future<void>.delayed(const Duration(milliseconds: 1100));
        cubit.stopSetTimer();

        expect(cubit.setTimer.value, isNull);
        expect(set.actualSeconds, 1);
        // Stopping early banks the time; ticking the set off stays the user's.
        expect(set.isCompleted, false);
      });

      test('keeps running past the plan and records the longer hold', () async {
        final (cubit, exercise) = await timedSession(targetSeconds: 1);
        final set = exercise.sets.single;

        cubit.startSetTimer(exercise.id, set.id);
        await Future<void>.delayed(const Duration(milliseconds: 2100));

        // The planned second is a goal, not a cap — still going.
        expect(cubit.setTimer.value, isNotNull);
        expect(cubit.setTimer.value!.reachedTarget, true);
        expect(cubit.setTimer.value!.overtime, greaterThan(0));

        cubit.stopSetTimer();

        // Two seconds held against a one-second plan is what gets logged.
        expect(set.actualSeconds, 2);
        expect(set.isCompleted, true); // the plan was met
      });

      test('stopping short of the plan records but does not complete',
          () async {
        final (cubit, exercise) = await timedSession(targetSeconds: 60);
        final set = exercise.sets.single;

        cubit.startSetTimer(exercise.id, set.id);
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        cubit.stopSetTimer();

        expect(set.actualSeconds, 1);
        expect(set.isCompleted, false);
      });

      test('a false start records nothing', () async {
        final (cubit, exercise) = await timedSession();
        final set = exercise.sets.single;

        cubit.startSetTimer(exercise.id, set.id);
        cubit.cancelSetTimer();

        expect(cubit.setTimer.value, isNull);
        expect(set.actualSeconds, isNull);
      });

      test('only one hold runs at a time', () async {
        final (cubit, exercise) = await timedSession();
        cubit.addSet(exercise.id);
        final [first, second] = exercise.sets;

        cubit.startSetTimer(exercise.id, first.id);
        await Future<void>.delayed(const Duration(milliseconds: 1100));
        cubit.startSetTimer(exercise.id, second.id);

        // Starting the next hold banks the one in progress rather than
        // throwing the elapsed time away.
        expect(first.actualSeconds, 1);
        expect(cubit.setTimer.value!.setId, second.id);
      });

      test('finishing the workout stops the clock', () async {
        final (cubit, exercise) = await timedSession();
        cubit.startSetTimer(exercise.id, exercise.sets.single.id);
        await cubit.finish();
        expect(cubit.setTimer.value, isNull);
      });
    });

  });

  group('completion (mocked repository)', () {
    setUpAll(() => registerFallbackValue(_FakeSession()));

    late MockWorkoutRepository repo;
    late ActiveSession session;

    setUp(() {
      repo = MockWorkoutRepository();
      session = ActiveSession(id: 's', title: 'Quick Start', startedAt: 0);
      when(() => repo.startQuickStart()).thenAnswer((_) async => session);
      when(() => repo.finish(any())).thenAnswer((_) async {});
      when(() => repo.syncToPlan(any())).thenAnswer((_) async {});
    });

    test('finish with syncToPlan calls both finish and syncToPlan', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings());
      addTearDown(cubit.close);
      await cubit.startQuickStart();
      await cubit.finish(syncToPlan: true);

      verify(() => repo.finish(session)).called(1);
      verify(() => repo.syncToPlan(session)).called(1);
      expect(cubit.state.hasActive, false);
    });

    test('finish without syncToPlan never calls syncToPlan', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings());
      addTearDown(cubit.close);
      await cubit.startQuickStart();
      await cubit.finish(syncToPlan: false);

      verify(() => repo.finish(session)).called(1);
      verifyNever(() => repo.syncToPlan(any()));
    });
  });
}
