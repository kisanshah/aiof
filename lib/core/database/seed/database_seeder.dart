import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../app_database.dart';
import '../daos/exercise_dao.dart';
import 'exercise_seed.dart';

/// Populates the master exercise catalog on first launch (idempotent — only
/// runs when the table is empty). Uses deterministic slug ids so re-runs never
/// create duplicates.
@lazySingleton
class DatabaseSeeder {
  DatabaseSeeder(this._exerciseDao);

  final ExerciseDao _exerciseDao;

  Future<void> ensureSeeded() async {
    final existing = await _exerciseDao.countAll();
    if (existing > 0) return;
    await _exerciseDao.insertAll(kSeedExercises.map(_toCompanion).toList());
  }

  ExercisesCompanion _toCompanion(SeedExercise s) {
    return ExercisesCompanion.insert(
      id: _slug(s.name),
      name: s.name,
      primaryMuscle: s.primary,
      secondaryMuscles: s.secondary,
      category: s.category,
      equipment: s.equipment,
      executionSteps: s.steps,
      formTips: s.tips,
      createdAt: 0,
      prepInstructions: Value(s.prep),
      isCustom: const Value(false),
    );
  }

  String _slug(String name) {
    final base = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return 'seed_$base';
  }
}
