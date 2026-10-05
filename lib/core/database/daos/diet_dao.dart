import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'diet_dao.g.dart';

@DriftAccessor(tables: [DietGoals])
class DietDao extends DatabaseAccessor<AppDatabase> with _$DietDaoMixin {
  DietDao(super.db);

  /// Watches the current active diet goal.
  Stream<DietGoalEntry?> watchActiveGoal() {
    return (select(dietGoals)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  /// Fetches the current active diet goal once.
  Future<DietGoalEntry?> getActiveGoal() {
    return (select(dietGoals)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(expression: t.updatedAt, mode: OrderingMode.desc),
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Inserts or replaces the active goal atomically.
  Future<void> saveGoal(DietGoalsCompanion goal) async {
    await transaction(() async {
      // Deactivate any existing active goal
      await (update(dietGoals)..where((t) => t.isActive.equals(true)))
          .write(const DietGoalsCompanion(isActive: Value(false)));

      // Insert new active goal
      await into(dietGoals).insert(goal, mode: InsertMode.insertOrReplace);
    });
  }

  /// Updates an existing goal by ID.
  Future<bool> updateGoal(DietGoalsCompanion goal) {
    return update(dietGoals).replace(goal);
  }
}
