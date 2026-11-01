import 'package:uuid/uuid.dart';

import '../../enums/enums.dart';
import '../../../features/routines/data/template_repository.dart';
import '../../../features/routines/domain/template_models.dart';
import '../../../features/workout/data/workout_repository.dart';
import '../../../features/workout/domain/active_models.dart';
import '../../../features/exercises/data/exercise_repository.dart';
import '../app_database.dart';
import '../daos/exercise_dao.dart';

/// Populates sample data for manual testing: a few custom exercises, a handful
/// of routines, and several completed (back-dated) workout sessions — enough to
/// light up the Progress dashboard and History. Debug-only; wired behind a
/// Settings button. Safe to call twice (it no-ops once routines exist, and
/// skips custom exercises that already exist by name).
class DevSeeder {
  DevSeeder(
    this._exerciseRepo,
    this._templateRepo,
    this._workoutRepo,
    this._exerciseDao,
  );

  final ExerciseRepository _exerciseRepo;
  final TemplateRepository _templateRepo;
  final WorkoutRepository _workoutRepo;
  final ExerciseDao _exerciseDao;
  final _uuid = const Uuid();

  Future<void> populate() async {
    var catalog = await _exerciseDao.watchAll().first;

    Future<void> custom(
      String name,
      Muscle muscle,
      Equipment equipment,
      TrackingType tracking,
    ) async {
      if (catalog.any((e) => e.name == name)) return;
      await _exerciseRepo.createCustom(
        name: name,
        primaryMuscle: muscle,
        equipment: equipment,
        tracking: tracking,
      );
    }

    await custom('Pistol Squat', Muscle.quads, Equipment.bodyweight,
        TrackingType.repsOnly);
    await custom('Weighted Plank', Muscle.abs, Equipment.bodyweight,
        TrackingType.timed);
    await custom('Landmine Press', Muscle.frontDelts, Equipment.barbell,
        TrackingType.weightReps);

    // Only seed routines + history once.
    final existing = await _templateRepo.watchTemplates().first;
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

    await _routine('Upper Strength', upper, const {1, 4});
    await _routine('Lower Strength', lower, const {2, 5});
    await _routine('Full Body', full, const {3});
    if (bw.isNotEmpty) await _routine('Bodyweight Burn', bw, const {6});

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
  ) async {
    if (exercises.isEmpty) return;
    final draft = _templateRepo.newDraft()
      ..title = title
      ..suggestedDays = {...days};
    for (final e in exercises) {
      draft.exercises.add(
        TemplateExerciseDraft(
          id: _templateRepo.newId(),
          exercise: e,
          tracking: e.tracking,
          sets: List.generate(
            3,
            (_) => TemplateSetDraft(
              id: _templateRepo.newId(),
              targetReps: e.tracking.hasReps ? 8 : null,
              targetWeight: e.tracking.hasWeight ? 40 : null,
              targetSeconds: e.tracking.isTimed ? 45 : null,
            ),
          ),
        ),
      );
    }
    await _templateRepo.saveDraft(draft);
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

    final session = ActiveSession(
      id: _uuid.v4(),
      title: title,
      startedAt: start,
      status: SessionStatus.completed,
      completedAt: end,
      exercises: [
        for (final e in exercises)
          ActiveExercise(
            id: _uuid.v4(),
            sourceExerciseId: e.id,
            name: e.name,
            primaryMuscle: e.primaryMuscle,
            secondaryMuscles: e.secondaryMuscles,
            equipment: e.equipment,
            tracking: e.tracking,
            sets: List.generate(3, (i) {
              final w = e.tracking.hasWeight ? 40 + i * 5.0 : null;
              return ActiveSet(
                id: _uuid.v4(),
                targetWeight: w,
                actualWeight: w,
                targetReps: e.tracking.hasReps ? 8 : null,
                actualReps: e.tracking.hasReps ? 10 - i : null,
                targetSeconds: e.tracking.isTimed ? 45 : null,
                actualSeconds: e.tracking.isTimed ? 45 : null,
                isCompleted: true,
                completedAt: end,
              );
            }),
          ),
      ],
    );
    await _workoutRepo.persist(session);
  }
}
