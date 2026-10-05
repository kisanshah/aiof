import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'food_dao.g.dart';

@DriftAccessor(tables: [Foods])
class FoodDao extends DatabaseAccessor<AppDatabase> with _$FoodDaoMixin {
  FoodDao(super.db);

  /// Watches all items in the user's pantry.
  Stream<List<FoodEntry>> watchPantry() {
    return (select(foods)
          ..where((t) => t.isInPantry.equals(true))
          ..orderBy([(t) => OrderingTerm(expression: t.name)]))
        .watch();
  }

  /// Watches the entire master food catalog.
  Stream<List<FoodEntry>> watchAll() {
    return (select(foods)..orderBy([(t) => OrderingTerm(expression: t.name)])).watch();
  }

  /// Returns all foods currently marked as in pantry.
  Future<List<FoodEntry>> getPantry() {
    return (select(foods)
          ..where((t) => t.isInPantry.equals(true))
          ..orderBy([(t) => OrderingTerm(expression: t.name)]))
        .get();
  }

  /// Returns all foods in the database.
  Future<List<FoodEntry>> getAll() {
    return (select(foods)..orderBy([(t) => OrderingTerm(expression: t.name)])).get();
  }

  /// Toggles whether a food item is present in the pantry.
  Future<void> togglePantry(String id, bool inPantry) {
    return (update(foods)..where((t) => t.id.equals(id)))
        .write(FoodsCompanion(isInPantry: Value(inPantry)));
  }

  /// Sets the exact list of pantry IDs transactionally.
  Future<void> updatePantryBatch(List<String> inPantryIds) async {
    await transaction(() async {
      // First, set all to false
      await update(foods).write(const FoodsCompanion(isInPantry: Value(false)));

      // Then, set specified IDs to true
      if (inPantryIds.isNotEmpty) {
        await (update(foods)..where((t) => t.id.isIn(inPantryIds)))
            .write(const FoodsCompanion(isInPantry: Value(true)));
      }
    });
  }

  /// Total count of foods in catalog.
  Future<int> countAll() async {
    final count = foods.id.count();
    final query = selectOnly(foods)..addColumns([count]);
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  /// Inserts a single food item.
  Future<void> insertOne(FoodsCompanion food) =>
      into(foods).insert(food, mode: InsertMode.insertOrReplace);

  /// Batch inserts catalog foods (used by seeder).
  Future<void> insertAll(List<FoodsCompanion> items) =>
      batch((b) => b.insertAll(foods, items, mode: InsertMode.insertOrReplace));

  /// Deletes a custom-created food.
  Future<int> deleteCustom(String id) {
    return (delete(foods)
          ..where((t) => t.id.equals(id) & t.isCustom.equals(true)))
        .go();
  }
}
