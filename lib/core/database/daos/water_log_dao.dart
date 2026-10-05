import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'water_log_dao.g.dart';

@DriftAccessor(tables: [DailyWaterLogs])
class WaterLogDao extends DatabaseAccessor<AppDatabase> with _$WaterLogDaoMixin {
  WaterLogDao(super.db);

  /// Watches water logged for a specific date ("YYYY-MM-DD").
  Stream<WaterLogEntry?> watchWaterForDate(String date) {
    return (select(dailyWaterLogs)..where((t) => t.date.equals(date))).watchSingleOrNull();
  }

  /// Gets water logged for a specific date once.
  Future<WaterLogEntry?> getWaterForDate(String date) {
    return (select(dailyWaterLogs)..where((t) => t.date.equals(date))).getSingleOrNull();
  }

  /// Adds [deltaMl] (or subtracts if negative) to the day's water intake.
  Future<int> addWater(String date, int deltaMl) async {
    return transaction(() async {
      final existing = await getWaterForDate(date);
      final current = existing?.amountMl ?? 0;
      final newAmount = (current + deltaMl).clamp(0, 15000);
      final now = DateTime.now().millisecondsSinceEpoch;

      await into(dailyWaterLogs).insertOnConflictUpdate(
        DailyWaterLogsCompanion.insert(
          date: date,
          amountMl: newAmount,
          updatedAt: now,
        ),
      );
      return newAmount;
    });
  }

  /// Sets absolute water amount for a date.
  Future<void> setWater(String date, int amountMl) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return into(dailyWaterLogs).insertOnConflictUpdate(
      DailyWaterLogsCompanion.insert(
        date: date,
        amountMl: amountMl.clamp(0, 15000),
        updatedAt: now,
      ),
    );
  }
}
