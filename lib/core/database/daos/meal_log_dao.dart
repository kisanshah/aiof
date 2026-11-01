import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../app_database.dart';
import '../tables.dart';

part 'meal_log_dao.g.dart';

@lazySingleton
@DriftAccessor(tables: [MealLogs])
class MealLogDao extends DatabaseAccessor<AppDatabase> with _$MealLogDaoMixin {
  MealLogDao(super.db);

  /// Everything logged on one ISO date, oldest first.
  Stream<List<MealLogEntry>> watchDay(String date) {
    return (select(mealLogs)
          ..where((t) => t.date.equals(date))
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .watch();
  }

  Future<List<MealLogEntry>> getDay(String date) {
    return (select(mealLogs)
          ..where((t) => t.date.equals(date))
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
  }

  /// The foods logged most often, newest first — what the add sheet shows
  /// before the user types anything, because people eat the same things.
  Future<List<MealLogEntry>> recent({int limit = 20}) async {
    final rows = await (select(mealLogs)
          ..orderBy([
            (t) => OrderingTerm(
                expression: t.createdAt, mode: OrderingMode.desc)
          ])
          ..limit(limit * 4))
        .get();
    final seen = <String>{};
    final unique = <MealLogEntry>[];
    for (final row in rows) {
      if (seen.add(row.foodName.toLowerCase())) unique.add(row);
      if (unique.length >= limit) break;
    }
    return unique;
  }

  Future<void> insertOne(MealLogsCompanion entry) =>
      into(mealLogs).insert(entry);

  /// Takes the row class rather than a companion: edits here always start from
  /// a loaded entry, and a partial companion would silently leave fields alone.
  Future<void> updateOne(MealLogEntry entry) =>
      update(mealLogs).replace(entry);

  Future<void> deleteOne(String id) =>
      (delete(mealLogs)..where((t) => t.id.equals(id))).go();

  /// Copies a whole day forward — the "same as yesterday" shortcut.
  Future<void> insertAll(List<MealLogsCompanion> entries) =>
      batch((b) => b.insertAll(mealLogs, entries));
}
