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
          ..where((t) => t.date.equals(date) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .watch();
  }

  Future<List<MealLogEntry>> getDay(String date) {
    return (select(mealLogs)
          ..where((t) => t.date.equals(date) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.createdAt)]))
        .get();
  }

  /// The foods logged most often, newest first — what the add sheet shows
  /// before the user types anything, because people eat the same things.
  Future<List<MealLogEntry>> recent({int limit = 20}) async {
    final rows = await (select(mealLogs)
          ..where((t) => t.deletedAt.isNull())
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

  Future<void> insertOne(MealLogsCompanion entry) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final stamped = entry.updatedAt.present
        ? entry
        : entry.copyWith(updatedAt: Value(now));
    return transaction(() async {
      await into(mealLogs).insert(stamped);
      await db.enqueueOutbox(
          'meal_logs', stamped.id.value, stamped.updatedAt.value);
    });
  }

  /// Takes the row class rather than a companion: edits here always start from
  /// a loaded entry, and a partial companion would silently leave fields alone.
  Future<void> updateOne(MealLogEntry entry) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final stamped = entry.copyWith(updatedAt: now);
    return transaction(() async {
      await update(mealLogs).replace(stamped);
      await db.enqueueOutbox('meal_logs', stamped.id, now);
    });
  }

  Future<void> deleteOne(String id) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(mealLogs)..where((t) => t.id.equals(id))).write(
        MealLogsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await db.enqueueOutbox('meal_logs', id, now);
    });
  }

  /// Copies a whole day forward — the "same as yesterday" shortcut.
  Future<void> insertAll(List<MealLogsCompanion> entries) {
    if (entries.isEmpty) return Future.value();
    final now = DateTime.now().millisecondsSinceEpoch;
    final stamped = [
      for (final e in entries)
        e.updatedAt.present ? e : e.copyWith(updatedAt: Value(now)),
    ];
    return transaction(() async {
      await batch((b) => b.insertAll(mealLogs, stamped));
      await db.enqueueOutboxBatch([
        for (final e in stamped)
          SyncOutboxCompanion.insert(
            entityTable: 'meal_logs',
            rowId: e.id.value,
            updatedAt: e.updatedAt.value,
          ),
      ]);
    });
  }
}
