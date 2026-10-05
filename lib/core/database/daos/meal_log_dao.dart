import 'package:drift/drift.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../tables.dart';

part 'meal_log_dao.g.dart';

@DriftAccessor(tables: [DailyMealLogs])
class MealLogDao extends DatabaseAccessor<AppDatabase> with _$MealLogDaoMixin {
  MealLogDao(super.db);

  /// Watches all meal entries for a specific date ("YYYY-MM-DD").
  Stream<List<DailyMealLogEntry>> watchLogsForDate(String date) {
    return (select(dailyMealLogs)
          ..where((t) => t.date.equals(date))
          ..orderBy([
            (t) => OrderingTerm(expression: t.loggedAt, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  /// Returns all meal entries for a specific date once.
  Future<List<DailyMealLogEntry>> getLogsForDate(String date) {
    return (select(dailyMealLogs)
          ..where((t) => t.date.equals(date))
          ..orderBy([
            (t) => OrderingTerm(expression: t.loggedAt, mode: OrderingMode.asc),
          ]))
        .get();
  }

  /// Inserts a new meal entry.
  Future<void> insertLog(DailyMealLogsCompanion entry) =>
      into(dailyMealLogs).insert(entry, mode: InsertMode.insertOrReplace);

  /// Toggles whether an item is eaten.
  Future<void> toggleEaten(String id, bool isEaten) {
    return (update(dailyMealLogs)..where((t) => t.id.equals(id)))
        .write(DailyMealLogsCompanion(isEaten: Value(isEaten)));
  }

  /// Deletes a logged item by ID.
  Future<int> deleteLog(String id) {
    return (delete(dailyMealLogs)..where((t) => t.id.equals(id))).go();
  }

  /// Clears all entries for a specific meal slot on a given date.
  Future<int> clearMeal(String date, MealType mealType) {
    return (delete(dailyMealLogs)
          ..where((t) => t.date.equals(date) & t.mealType.equalsValue(mealType)))
        .go();
  }

  /// Copies all entries from [fromDate] to [toDate] with updated IDs and timestamps.
  Future<void> copyDay({
    required String fromDate,
    required String toDate,
    required String Function() newIdGenerator,
  }) async {
    final sourceLogs = await getLogsForDate(fromDate);
    if (sourceLogs.isEmpty) return;

    final now = DateTime.now().millisecondsSinceEpoch;
    final newCompanions = sourceLogs.map((log) {
      return DailyMealLogsCompanion.insert(
        id: newIdGenerator(),
        date: toDate,
        mealType: log.mealType,
        foodName: log.foodName,
        foodId: Value(log.foodId),
        amount: log.amount,
        unit: log.unit,
        calories: log.calories,
        protein: log.protein,
        carbs: log.carbs,
        fat: log.fat,
        isEaten: const Value(true),
        loggedAt: now,
      );
    }).toList();

    await batch((b) => b.insertAll(dailyMealLogs, newCompanions));
  }
}
