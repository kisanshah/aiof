import 'dart:convert';

import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/database/seed/exercise_catalog_importer.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/routines/data/template_repository.dart';
import 'package:aiof/features/routines/domain/template_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ExerciseCatalogImporter importer;

  setUp(() {
    db = newTestDb();
    importer = ExerciseCatalogImporter(db.exerciseDao, db.metaDao);
  });
  tearDown(() => db.close());

  String doc(List<Map<String, dynamic>> exercises, {String at = '2026-01-01'}) {
    return jsonEncode({
      'schema': 1,
      'generatedAt': at,
      'count': exercises.length,
      'exercises': exercises,
    });
  }

  Map<String, dynamic> entry({
    String id = 'gv_0001',
    String name = 'Cable Fly',
    String primary = 'chest',
    String category = 'chest',
    String equipment = 'cable',
    String tracking = 'weightReps',
    List<String> secondary = const ['frontDelts'],
    List<String> steps = const ['Step one.', 'Step two.'],
  }) {
    return {
      'id': id,
      'name': name,
      'primaryMuscle': primary,
      'secondaryMuscles': secondary,
      'category': category,
      'equipment': equipment,
      'tracking': tracking,
      'prepInstructions': '',
      'executionSteps': steps,
      'formTips': const <String>[],
      'media': {'image': 'images/a.jpg', 'gif': 'videos/a.gif'},
    };
  }

  group('bundled asset', () {
    test('imports on first launch and records its version', () async {
      expect(await db.exerciseDao.countAll(), 0);

      final imported = await importer.ensureImported();

      expect(imported, greaterThan(1000));
      expect(await db.exerciseDao.countAll(), imported);
      expect(await db.metaDao.get(ExerciseCatalogImporter.versionKey),
          isNotNull);
    });

    test('a second launch does no work at all', () async {
      final first = await importer.ensureImported();
      final second = await importer.ensureImported();

      expect(second, 0);
      expect(await db.exerciseDao.countAll(), first);
    });

    test('rows land in a state the app can actually render', () async {
      await importer.ensureImported();
      final all = await db.exerciseDao.watchAll().first;

      for (final e in all.take(50)) {
        expect(e.name, isNotEmpty);
        expect(e.executionSteps, isNotEmpty);
        expect(e.isCustom, isFalse);
        expect(e.category, e.primaryMuscle.category);
        expect(e.secondaryMuscles, isNot(contains(e.primaryMuscle)));
      }
      expect(all.any((e) => e.tracking == TrackingType.timed), isTrue);
      expect(all.any((e) => e.tracking == TrackingType.repsOnly), isTrue);
      expect(all.any((e) => e.tracking == TrackingType.weightReps), isTrue);
    });
  });

  group('importFromJson', () {
    test('updates an existing row instead of duplicating it', () async {
      await importer.importFromJson(doc([entry(name: 'Cable Fly')]));
      await importer
          .importFromJson(doc([entry(name: 'Cable Crossover')], at: '2026-02'));

      final all = await db.exerciseDao.watchAll().first;
      expect(all, hasLength(1));
      expect(all.single.name, 'Cable Crossover');
    });

    test('a re-import keeps routines pointing at their exercises', () async {
      // The reason this upserts rather than replaces: a delete would cascade
      // into template_exercises and silently gut the user's routines.
      await importer.importFromJson(doc([entry()]));
      const uuid = Uuid();
      final templates = TemplateRepository(
          db.templateDao, db.exerciseDao, uuid, FakeNotificationService());
      final exercise = (await db.exerciseDao.watchAll().first).single;
      final draft = templates.newDraft()..title = 'Push';
      draft.exercises.add(TemplateExerciseDraft(
        id: templates.newId(),
        exercise: exercise,
        sets: [TemplateSetDraft(id: templates.newId(), targetReps: 10)],
      ));
      await templates.saveDraft(draft);

      await importer
          .importFromJson(doc([entry(name: 'Cable Crossover')], at: '2026-03'));

      final reloaded = await templates.loadDraft(draft.id);
      expect(reloaded, isNotNull);
      expect(reloaded.exercises.single.exercise.id, 'gv_0001');
      expect(reloaded.exercises.single.sets, hasLength(1));
    });

    test('skips rows carrying values this build does not know', () async {
      final count = await importer.importFromJson(doc([
        entry(id: 'gv_1', name: 'Good'),
        entry(id: 'gv_2', name: 'Bad muscle', primary: 'gluteusMaximus'),
        entry(id: 'gv_3', name: 'Bad equipment', equipment: 'sledgehammer'),
        entry(id: 'gv_4', name: 'No steps', steps: const []),
      ]));

      // A hosted catalog can outrun the installed app; one unknown value must
      // not cost the user the whole import.
      expect(count, 1);
      expect((await db.exerciseDao.watchAll().first).single.name, 'Good');
    });

    test('drops an unknown secondary muscle but keeps the exercise', () async {
      await importer.importFromJson(doc([
        entry(secondary: const ['triceps', 'serratusAnterior'])
      ]));

      final row = (await db.exerciseDao.watchAll().first).single;
      expect(row.secondaryMuscles, [Muscle.triceps]);
    });

    test('falls back to weight and reps when tracking is unreadable', () async {
      await importer.importFromJson(doc([entry(tracking: 'stopwatch')]));
      expect((await db.exerciseDao.watchAll().first).single.tracking,
          TrackingType.weightReps);
    });

    test('an empty document leaves the catalog and version alone', () async {
      expect(await importer.importFromJson(doc([])), 0);
      expect(await db.exerciseDao.countAll(), 0);
      expect(
          await db.metaDao.get(ExerciseCatalogImporter.versionKey), isNull);
    });
  });

  test('the curated seed survives alongside the import', () async {
    // Ordering guard: the curated seeder bails out as soon as the catalog has
    // any rows, so it has to run before the 1,200-row import.
    await testSeeder(db).ensureSeeded();
    final all = await db.exerciseDao.watchAll().first;

    expect(all.any((e) => e.id.startsWith('seed_')), isTrue,
        reason: 'curated catalog was skipped');
    expect(all.any((e) => e.id.startsWith('gv_')), isTrue,
        reason: 'imported catalog was skipped');
  });
}
