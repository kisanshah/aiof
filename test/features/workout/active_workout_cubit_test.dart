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

    test('toggleSetComplete commits ghost targets, computes volume, starts rest', () async {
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
      expect(cubit.rest.value, isNotNull); // rest timer auto-started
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

    test('rest timer start / adjust / skip', () async {
      final cubit = ActiveWorkoutCubit(repo, uuid, testSettings(db));
      addTearDown(cubit.close);
      await cubit.startQuickStart();
      cubit.startRest(const Duration(seconds: 60));
      expect(cubit.rest.value!.total, const Duration(seconds: 60));
      cubit.adjustRest(const Duration(seconds: 15));
      expect(cubit.rest.value!.remaining, const Duration(seconds: 75));
      cubit.skipRest();
      expect(cubit.rest.value, isNull);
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
