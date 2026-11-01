import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'exercise_dao.g.dart';

@DriftAccessor(tables: [Exercises])
class ExerciseDao extends DatabaseAccessor<AppDatabase>
    with _$ExerciseDaoMixin {
  ExerciseDao(super.db);

  /// Reactive stream of the full catalog, alphabetical. Filtering/search is
  /// applied in-memory by the catalog cubit so results stay instant.
  Stream<List<Exercise>> watchAll() {
    return (select(exercises)
          ..orderBy([(t) => OrderingTerm(expression: t.name)]))
        .watch();
  }

  Future<List<Exercise>> getAll() {
    return (select(exercises)
          ..orderBy([(t) => OrderingTerm(expression: t.name)]))
        .get();
  }

  Future<List<Exercise>> getByIds(List<String> ids) {
    if (ids.isEmpty) return Future.value(const []);
    return (select(exercises)..where((t) => t.id.isIn(ids))).get();
  }

  Future<int> countAll() async {
    final count = exercises.id.count();
    final query = selectOnly(exercises)..addColumns([count]);
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  Future<void> insertOne(ExercisesCompanion exercise) =>
      into(exercises).insert(exercise);

  Future<void> insertAll(List<ExercisesCompanion> items) =>
      batch((b) => b.insertAll(exercises, items));

  /// Insert-or-update by id, for the imported catalog. Deliberately not an
  /// insert-or-*replace*: replacing deletes the row first, and routines and
  /// session history reference exercises by id.
  Future<void> upsertAll(List<ExercisesCompanion> items) =>
      batch((b) => b.insertAllOnConflictUpdate(exercises, items));
}
