import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../daos/exercise_dao.dart';
import 'exercise_catalog_importer.dart';
import 'food_catalog_importer.dart';
import 'exercise_seed.dart';

/// Populates the master exercise and food catalogs on first launch (idempotent).
@lazySingleton
class DatabaseSeeder {
  DatabaseSeeder(this._exerciseDao, this._catalogImporter, this._foodImporter);

  final ExerciseDao _exerciseDao;
  final ExerciseCatalogImporter _catalogImporter;
  final FoodCatalogImporter _foodImporter;

  Future<void> ensureSeeded() async {
    // Order matters: the curated seed below bails out as soon as the catalog
    // has any rows, so it has to run before the import adds 1,200 of them.
    await _seedExercises();
    await _catalogImporter.ensureImported();
    await _foodImporter.ensureImported();
  }

  Future<void> _seedExercises() async {
    final existing = await _exerciseDao.countAll();
    if (existing > 0) return;
    await _exerciseDao.insertAll(kSeedExercises.map(_toExerciseCompanion).toList());
  }


  ExercisesCompanion _toExerciseCompanion(SeedExercise s) {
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
      tracking: Value(
        s.tracking ??
            (s.equipment == Equipment.bodyweight
                ? TrackingType.repsOnly
                : TrackingType.weightReps),
      ),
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
