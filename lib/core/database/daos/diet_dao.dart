import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../app_database.dart';
import '../tables.dart';

part 'diet_dao.g.dart';

@lazySingleton
@DriftAccessor(tables: [DietGoals])
class DietDao extends DatabaseAccessor<AppDatabase> with _$DietDaoMixin {
  DietDao(super.db);

  Stream<DietGoalEntry?> watchActiveGoal() {
    return (select(dietGoals)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(
                expression: t.updatedAt, mode: OrderingMode.desc)
          ])
          ..limit(1))
        .watchSingleOrNull();
  }

  Future<DietGoalEntry?> getActiveGoal() {
    return (select(dietGoals)
          ..where((t) => t.isActive.equals(true))
          ..orderBy([
            (t) => OrderingTerm(
                expression: t.updatedAt, mode: OrderingMode.desc)
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Saves [goal] as the only active goal. Older goals are retired rather than
  /// deleted so a future "goal history" view has something to show.
  Future<void> saveGoal(DietGoalsCompanion goal) async {
    await transaction(() async {
      await (update(dietGoals)..where((t) => t.isActive.equals(true)))
          .write(const DietGoalsCompanion(isActive: Value(false)));
      await into(dietGoals).insertOnConflictUpdate(goal);
    });
  }
}
