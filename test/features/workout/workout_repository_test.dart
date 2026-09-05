import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/routines/data/template_repository.dart';
import 'package:aiof/features/routines/domain/template_models.dart';
import 'package:aiof/features/workout/data/workout_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late AppDatabase db;
  late TemplateRepository templateRepo;
  late WorkoutRepository workoutRepo;
  const uuid = Uuid();

  setUp(() async {
    db = await seededTestDb();
    templateRepo =
        TemplateRepository(db.templateDao, db.exerciseDao, uuid, FakeNotificationService());
    workoutRepo = WorkoutRepository(db.sessionDao, db.templateDao, db.exerciseDao, uuid);
  });
  tearDown(() => db.close());

  Future<String> makeTemplate() async {
    final all = await db.exerciseDao.watchAll().first;
    final bench = all.firstWhere((e) => e.name == 'Barbell Bench Press');
    final draft = templateRepo.newDraft()..title = 'Push';
    draft.exercises.add(TemplateExerciseDraft(
      id: templateRepo.newId(),
      exercise: bench,
      sets: [
        TemplateSetDraft(id: templateRepo.newId(), setType: SetType.working, targetReps: 8, targetWeight: 80),
        TemplateSetDraft(id: templateRepo.newId(), setType: SetType.working, targetReps: 8, targetWeight: 80),
      ],
    ));
    await templateRepo.saveDraft(draft);
    return draft.id;
  }

  test('startFromTemplate clones a frozen snapshot with targets', () async {
    final tid = await makeTemplate();
    final session = await workoutRepo.startFromTemplate(tid);

    expect(session.templateId, tid);
    expect(session.title, 'Push');
    expect(session.exercises.single.name, 'Barbell Bench Press');
    expect(session.exercises.single.sourceExerciseId, isNotNull);
    expect(session.exercises.single.sets.length, 2);
    expect(session.exercises.single.sets.first.targetWeight, 80);
    expect(session.completedSetCount, 0);
  });

  test('snapshot is independent of the source template', () async {
    final tid = await makeTemplate();
    await workoutRepo.startFromTemplate(tid);
    await templateRepo.deleteTemplate(tid);

    final restored = await workoutRepo.restoreActive();
    expect(restored, isNotNull);
    expect(restored!.exercises.single.name, 'Barbell Bench Press');
  });

  test('persist + restoreActive round-trips logged values', () async {
    final tid = await makeTemplate();
    final session = await workoutRepo.startFromTemplate(tid);
    session.exercises.single.sets.first
      ..actualWeight = 82.5
      ..actualReps = 7
      ..isCompleted = true
      ..completedAt = 123;
    await workoutRepo.persist(session);

    final restored = await workoutRepo.restoreActive();
    expect(restored!.exercises.single.sets.first.actualWeight, 82.5);
    expect(restored.exercises.single.sets.first.isCompleted, true);
    expect(restored.completedSetCount, 1);
  });

  test('quick start creates a blank active session', () async {
    final session = await workoutRepo.startQuickStart();
    expect(session.title, 'Quick Start');
    expect(session.templateId, isNull);
    expect(session.exercises, isEmpty);
    expect((await workoutRepo.restoreActive())!.id, session.id);
  });

  test('finish removes it from the active slot', () async {
    final session = await workoutRepo.startQuickStart();
    await workoutRepo.finish(session);
    expect(await workoutRepo.restoreActive(), isNull);
  });

  test('discard deletes the session', () async {
    final session = await workoutRepo.startQuickStart();
    await workoutRepo.discard(session);
    expect(await workoutRepo.restoreActive(), isNull);
  });

  test('syncToPlan overwrites template targets with session actuals', () async {
    final tid = await makeTemplate();
    final session = await workoutRepo.startFromTemplate(tid);
    session.exercises.single.sets.first
      ..actualWeight = 90
      ..actualReps = 6
      ..isCompleted = true;
    await workoutRepo.syncToPlan(session);

    final loaded = await templateRepo.loadDraft(tid);
    expect(loaded.exercises.single.sets.first.targetWeight, 90);
    expect(loaded.exercises.single.sets.first.targetReps, 6);
  });
}
