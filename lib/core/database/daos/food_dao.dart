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
    return (select(foods)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.name)]))
        .watch();
  }

  Future<int> countAll() async {
    final count = foods.id.count();
    final query = selectOnly(foods)
      ..addColumns([count])
      ..where(foods.deletedAt.isNull());
    return (await query.getSingle()).read(count) ?? 0;
  }

  Future<FoodEntry?> getById(String id) =>
      (select(foods)..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
          .getSingleOrNull();

  /// Case-insensitive name/brand search. The catalog is small enough that a
  /// LIKE scan beats carrying an FTS table.
  Future<List<FoodEntry>> search(String term, {int limit = 40}) {
    final pattern = '%${term.trim().toLowerCase()}%';
    return (select(foods)
          ..where((t) =>
              t.deletedAt.isNull() &
              (t.name.lower().like(pattern) | t.brand.lower().like(pattern)))
          ..orderBy([(t) => OrderingTerm(expression: t.name)])
          ..limit(limit))
        .get();
  }

  Future<void> insertOne(FoodsCompanion food) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final stamped = food.updatedAt.present
        ? food
        : food.copyWith(updatedAt: Value(now));
    return transaction(() async {
      await into(foods).insert(stamped);
      if (stamped.isCustom.present && stamped.isCustom.value) {
        await db.enqueueOutbox('foods', stamped.id.value, stamped.updatedAt.value);
      }
    });
  }

  /// Insert-or-update by id. Never insert-or-*replace*: meal logs hold a soft
  /// reference to these ids.
  Future<void> upsertAll(List<FoodsCompanion> items) =>
      batch((b) => b.insertAllOnConflictUpdate(foods, items));

  Future<void> deleteFood(String id) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      final existing = await getById(id);
      if (existing == null) return;
      await (update(foods)..where((t) => t.id.equals(id))).write(
        FoodsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      if (existing.isCustom) {
        await db.enqueueOutbox('foods', id, now);
      }
    });
  }
}
