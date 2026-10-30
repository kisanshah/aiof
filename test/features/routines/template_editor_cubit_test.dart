import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/routines/data/template_repository.dart';
import 'package:aiof/features/routines/domain/template_models.dart';
import 'package:aiof/features/routines/presentation/cubit/template_editor_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late AppDatabase db;
  late TemplateRepository repo;

  setUp(() async {
    db = await seededTestDb();
    repo = TemplateRepository(
        db.templateDao, db.exerciseDao, const Uuid(), FakeNotificationService());
  });
  tearDown(() => db.close());

  test('new draft gates canSave on title + exercises, then persists', () async {
    final cubit = TemplateEditorCubit(repo);
    addTearDown(cubit.close);
    await cubit.load(null);
    expect(cubit.state.draft, isNotNull);
    expect(cubit.state.canSave, false);

    cubit.setTitle('Push');
    expect(cubit.state.canSave, false); // no exercises yet

    final all = await db.exerciseDao.watchAll().first;
    cubit.addExercises([all.firstWhere((e) => e.name == 'Barbell Bench Press')]);
    expect(cubit.state.canSave, true);
    expect(cubit.state.draft!.exercises.single.sets.length, 1); // one set by default

    expect(await cubit.save(), true);
    expect((await repo.watchTemplates().first).length, 1);
  });

  test('add/remove set and set-type edits mutate the draft', () async {
    final cubit = TemplateEditorCubit(repo);
    addTearDown(cubit.close);
    await cubit.load(null);
    cubit.setTitle('X');
    final all = await db.exerciseDao.watchAll().first;
    cubit.addExercises([all.first]);
    final ex = cubit.state.draft!.exercises.single;
    final before = ex.sets.length;

    cubit.addSet(ex.id);
    expect(ex.sets.length, before + 1);
    cubit.updateSetType(ex.id, ex.sets.first.id, SetType.failure);
    expect(ex.sets.first.setType, SetType.failure);
    cubit.removeSet(ex.id, ex.sets.last.id);
    expect(ex.sets.length, before);
  });

  test('loads an existing template for editing', () async {
    final all = await db.exerciseDao.watchAll().first;
    final draft = repo.newDraft()..title = 'Legs';
    draft.exercises.add(TemplateExerciseDraft(
      id: repo.newId(),
      exercise: all.firstWhere((e) => e.name == 'Back Squat'),
      sets: [TemplateSetDraft(id: repo.newId(), targetReps: 5, targetWeight: 100)],
    ));
    await repo.saveDraft(draft);

    final cubit = TemplateEditorCubit(repo);
    addTearDown(cubit.close);
    await cubit.load(draft.id);
    expect(cubit.state.draft!.title, 'Legs');
    expect(cubit.state.draft!.exercises.single.exercise.name, 'Back Squat');
    expect(cubit.state.draft!.exercises.single.sets.single.targetWeight, 100);
  });
}
