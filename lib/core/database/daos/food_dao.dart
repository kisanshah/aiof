import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../app_database.dart';
import '../tables.dart';

part 'food_dao.g.dart';

@lazySingleton
@DriftAccessor(tables: [Foods])
class FoodDao extends DatabaseAccessor<AppDatabase> with _$FoodDaoMixin {
  FoodDao(super.db);

  Stream<List<FoodEntry>> watchAll() {
    return (select(foods)..orderBy([(t) => OrderingTerm(expression: t.name)]))
        .watch();
  }

  Future<int> countAll() async {
    final count = foods.id.count();
    final query = selectOnly(foods)..addColumns([count]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  Future<FoodEntry?> getById(String id) =>
      (select(foods)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Case-insensitive name/brand search. The catalog is small enough that a
  /// LIKE scan beats carrying an FTS table.
  Future<List<FoodEntry>> search(String term, {int limit = 40}) {
    final pattern = '%${term.trim().toLowerCase()}%';
    return (select(foods)
          ..where((t) =>
              t.name.lower().like(pattern) | t.brand.lower().like(pattern))
          ..orderBy([(t) => OrderingTerm(expression: t.name)])
          ..limit(limit))
        .get();
  }

  Future<void> insertOne(FoodsCompanion food) => into(foods).insert(food);

  /// Insert-or-update by id. Never insert-or-*replace*: meal logs hold a soft
  /// reference to these ids.
  Future<void> upsertAll(List<FoodsCompanion> items) =>
      batch((b) => b.insertAllOnConflictUpdate(foods, items));

  Future<void> deleteFood(String id) =>
      (delete(foods)..where((t) => t.id.equals(id))).go();
}
