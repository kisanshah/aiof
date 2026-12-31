import 'package:drift/drift.dart' show Value;
import 'package:uuid/uuid.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../daos/exercise_dao.dart';
import '../daos/session_dao.dart';
import '../daos/template_dao.dart';

/// Populates sample data for manual testing: a few custom exercises, a handful
/// of routines, and several completed (back-dated) workout sessions — enough to
/// light up the Progress dashboard and History. Debug-only; wired behind a
/// Settings button. Safe to call twice (it no-ops once routines exist, and
/// skips custom exercises that already exist by name).
class DevSeeder {
  DevSeeder(
    this._exerciseDao,
    this._templateDao,
    this._sessionDao,
  );

  final ExerciseDao _exerciseDao;
  final TemplateDao _templateDao;
  final SessionDao _sessionDao;
  final _uuid = const Uuid();

  Future<void> populate() async {
    var catalog = await _exerciseDao.watchAll().first;
    final now = DateTime.now().millisecondsSinceEpoch;

    Future<void> custom(
      String name,
      Muscle muscle,
      Equipment equipment,
      TrackingType tracking,
    ) async {
      if (catalog.any((e) => e.name == name)) return;
      await _exerciseDao.insertOne(
        ExercisesCompanion.insert(
          id: _uuid.v4(),
          name: name,
          primaryMuscle: muscle,
          secondaryMuscles: const [],
          category: muscle.category,
          equipment: equipment,
          executionSteps: const [],
          formTips: const [],
          createdAt: now,
          prepInstructions: const Value(''),
          isCustom: const Value(true),
          tracking: Value(tracking),
        ),
      );
    }

    await custom('Pistol Squat', Muscle.quads, Equipment.bodyweight,
        TrackingType.repsOnly);
    await custom('Weighted Plank', Muscle.abs, Equipment.bodyweight,
        TrackingType.timed);
    await custom('Landmine Press', Muscle.frontDelts, Equipment.barbell,
        TrackingType.weightReps);

    // Only seed routines + history once.
    final existing = await _templateDao.watchTemplates().first;
    if (existing.isNotEmpty) return;

    catalog = await _exerciseDao.watchAll().first;

    // Pick from the curated catalog, not the imported one. The catalog is
    // ordered by name and the import adds ~1,200 rows, so slicing it by
    // position would fill "Upper Strength" with whatever starts with "A".
    final curated = catalog.where((e) => e.id.startsWith('seed_')).toList();
    final pool = curated.isEmpty ? catalog : curated;

    List<Exercise> pick(int n, bool Function(Exercise) where) =>
        pool.where(where).take(n).toList();

    bool weighted(Exercise e) => e.tracking == TrackingType.weightReps;
    const upperBody = {
      MuscleCategory.chest,
      MuscleCategory.back,
      MuscleCategory.shoulders,
      MuscleCategory.arms,
    };

    final upper = pick(4, (e) => weighted(e) && upperBody.contains(e.category));
    final lower =
        pick(4, (e) => weighted(e) && e.category == MuscleCategory.legs);
    // One per region, so the sample session spans the whole body map.
    final full = [
      for (final category in [
        MuscleCategory.chest,
        MuscleCategory.back,
        MuscleCategory.legs,
        MuscleCategory.shoulders,
      ])
        ...pick(1, (e) => weighted(e) && e.category == category),
    ];
    final bw = pick(3, (e) => !weighted(e));

    await _routine('Upper Strength', upper, const {1, 4}, now);
    await _routine('Lower Strength', lower, const {2, 5}, now);
    await _routine('Full Body', full, const {3}, now);
    if (bw.isNotEmpty) await _routine('Bodyweight Burn', bw, const {6}, now);

    // Back-dated completed sessions so Progress/History/consistency have data.
    await _logSession('Upper Strength', upper, daysAgo: 1);
    await _logSession('Lower Strength', lower, daysAgo: 3);
    await _logSession('Full Body', full, daysAgo: 5);
    await _logSession('Upper Strength', upper, daysAgo: 8);
  }

  Future<void> _routine(
    String title,
    List<Exercise> exercises,
    Set<int> days,
    int now,
  ) async {
    if (exercises.isEmpty) return;
    final templateId = _uuid.v4();
    final exerciseRows = <TemplateExercisesCompanion>[];
    final setRows = <TemplateSetsCompanion>[];

    for (var ei = 0; ei < exercises.length; ei++) {
      final e = exercises[ei];
      final teId = _uuid.v4();
      exerciseRows.add(
        TemplateExercisesCompanion.insert(
          id: teId,
          templateId: templateId,
          exerciseId: e.id,
          orderIndex: ei,
          tracking: Value(e.tracking),
        ),
      );
      for (var si = 0; si < 3; si++) {
        setRows.add(
          TemplateSetsCompanion.insert(
            id: _uuid.v4(),
            templateExerciseId: teId,
            orderIndex: si,
            setType: SetType.working,
            targetReps: Value(e.tracking.hasReps ? 8 : null),
            targetWeight: Value(e.tracking.hasWeight ? 40 : null),
            targetSeconds: Value(e.tracking.isTimed ? 45 : null),
          ),
        );
      }
    }

    await _templateDao.upsertTemplateGraph(
      template: RoutineTemplatesCompanion.insert(
        id: templateId,
        title: title,
        suggestedDays: days.toList(),
        createdAt: now,
        updatedAt: now,
      ),
      exerciseRows: exerciseRows,
      setRows: setRows,
    );
  }

  Future<void> _logSession(
    String title,
    List<Exercise> exercises, {
    required int daysAgo,
  }) async {
    if (exercises.isEmpty) return;
    final start = DateTime.now()
        .subtract(Duration(days: daysAgo, hours: 1))
        .millisecondsSinceEpoch;
    final end = start + const Duration(minutes: 45).inMilliseconds;
    final sessionId = _uuid.v4();
    final exerciseRows = <SessionExercisesCompanion>[];
    final setRows = <SessionSetsCompanion>[];

    for (var ei = 0; ei < exercises.length; ei++) {
      final e = exercises[ei];
      final seId = _uuid.v4();
      exerciseRows.add(
        SessionExercisesCompanion.insert(
          id: seId,
          sessionId: sessionId,
          sourceExerciseId: Value(e.id),
          name: e.name,
          primaryMuscle: e.primaryMuscle,
          secondaryMuscles: e.secondaryMuscles,
          equipment: e.equipment,
          tracking: Value(e.tracking),
          orderIndex: ei,
        ),
      );
      for (var si = 0; si < 3; si++) {
        final w = e.tracking.hasWeight ? 40 + si * 5.0 : null;
        setRows.add(
          SessionSetsCompanion.insert(
            id: _uuid.v4(),
            sessionExerciseId: seId,
            orderIndex: si,
            setType: SetType.working,
            targetWeight: Value(w),
            actualWeight: Value(w),
            targetReps: Value(e.tracking.hasReps ? 8 : null),
            actualReps: Value(e.tracking.hasReps ? 10 - si : null),
            targetSeconds: Value(e.tracking.isTimed ? 45 : null),
            actualSeconds: Value(e.tracking.isTimed ? 45 : null),
            isCompleted: const Value(true),
            completedAt: Value(end),
          ),
        );
      }
    }

    await _sessionDao.saveGraph(
      session: WorkoutSessionsCompanion.insert(
        id: sessionId,
        title: title,
        startedAt: start,
        status: SessionStatus.completed,
        completedAt: Value(end),
      ),
      exercises: exerciseRows,
      sets: setRows,
    );
  }
}
