import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/routines/data/template_repository.dart';
import 'package:aiof/features/routines/domain/template_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late AppDatabase db;
  late TemplateRepository repo;
  late FakeNotificationService notifications;
  const uuid = Uuid();

  setUp(() async {
    db = await seededTestDb();
    notifications = FakeNotificationService();
    repo = TemplateRepository(db.templateDao, db.exerciseDao, uuid, notifications);
  });
  tearDown(() => db.close());

  Future<Exercise> exercise(String name) async {
    final all = await db.exerciseDao.watchAll().first;
    return all.firstWhere((e) => e.name == name);
  }

  Future<TemplateDraft> buildDraft(String title, List<Exercise> exercises) async {
    final draft = repo.newDraft()..title = title;
    for (final ex in exercises) {
      draft.exercises.add(TemplateExerciseDraft(
        id: repo.newId(),
        exercise: ex,
        sets: [
          TemplateSetDraft(id: repo.newId(), setType: SetType.warmup, targetReps: 10, targetWeight: 40),
          TemplateSetDraft(id: repo.newId(), setType: SetType.working, targetReps: 8, targetWeight: 80),
        ],
      ));
    }
    return draft;
  }

  test('saveDraft persists and loadDraft round-trips the whole graph', () async {
    final draft = await buildDraft('Push', [await exercise('Barbell Bench Press')])
      ..suggestedDays.addAll({1, 3, 5});
    await repo.saveDraft(draft);

    final loaded = await repo.loadDraft(draft.id);
    expect(loaded.title, 'Push');
    expect(loaded.suggestedDays, {1, 3, 5});
    expect(loaded.exercises.single.exercise.name, 'Barbell Bench Press');
    expect(loaded.exercises.single.sets.length, 2);
    expect(loaded.exercises.single.sets[0].setType, SetType.warmup);
    expect(loaded.exercises.single.sets[1].targetWeight, 80);
  });

  test('saveDraft schedules reminders with days, cancels without', () async {
    final withDays = await buildDraft('Push', [await exercise('Barbell Bench Press')])
      ..suggestedDays.add(1);
    await repo.saveDraft(withDays);
    expect(notifications.scheduleCalls, 1);

    final noDays = await buildDraft('Legs', [await exercise('Back Squat')]);
    await repo.saveDraft(noDays);
    expect(notifications.cancelCalls, greaterThanOrEqualTo(1));
  });

  test('editing replaces the graph without leaving orphan sets', () async {
    final draft = await buildDraft('Push', [await exercise('Barbell Bench Press')]);
    await repo.saveDraft(draft);
    draft.exercises.single.sets.removeLast();
    await repo.saveDraft(draft);

    final loaded = await repo.loadDraft(draft.id);
    expect(loaded.exercises.single.sets.length, 1);
  });

  test('duplicateTemplate creates an independent copy (no reminders)', () async {
    final draft = await buildDraft('Push', [await exercise('Barbell Bench Press')])
      ..suggestedDays.add(1);
    await repo.saveDraft(draft);

    await repo.duplicateTemplate(draft.id);
    final templates = await repo.watchTemplates().first;
    expect(templates.length, 2);
    final copy = templates.firstWhere((t) => t.id != draft.id);
    expect(copy.title, 'Push (Copy)');
    expect(copy.suggestedDays, isEmpty);

    final copyDraft = await repo.loadDraft(copy.id);
    expect(copyDraft.exercises.single.id, isNot(draft.exercises.single.id));
  });

  test('deleteTemplate cascades to its exercises', () async {
    final draft = await buildDraft('Push', [await exercise('Barbell Bench Press')]);
    await repo.saveDraft(draft);
    await repo.deleteTemplate(draft.id);
    expect(await repo.watchTemplates().first, isEmpty);
    expect(await db.templateDao.getExercises(draft.id), isEmpty);
  });

  test('watchExerciseCounts reflects per-template counts', () async {
    final draft = await buildDraft(
        'Full', [await exercise('Barbell Bench Press'), await exercise('Back Squat')]);
    await repo.saveDraft(draft);
    final counts = await repo.watchExerciseCounts().first;
    expect(counts[draft.id], 2);
  });
}
