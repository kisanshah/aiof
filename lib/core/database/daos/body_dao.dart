import 'package:drift/drift.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../tables.dart';

part 'body_dao.g.dart';

@DriftAccessor(tables: [BodyMeasurements])
class BodyDao extends DatabaseAccessor<AppDatabase> with _$BodyDaoMixin {
  BodyDao(super.db);

  /// Every entry of [type], oldest first (chart-ready ordering).
  Future<List<BodyMeasurementEntry>> history(MeasurementType type) {
    return (select(bodyMeasurements)
          ..where((t) => t.type.equalsValue(type) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.measuredAt)]))
        .get();
  }

  Stream<List<BodyMeasurementEntry>> watchHistory(MeasurementType type) {
    return (select(bodyMeasurements)
          ..where((t) => t.type.equalsValue(type) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.measuredAt)]))
        .watch();
  }

  /// All entries across every type, newest first — backs the combined log list.
  Future<List<BodyMeasurementEntry>> all() {
    return (select(bodyMeasurements)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(
                expression: t.measuredAt, mode: OrderingMode.desc)
          ]))
        .get();
  }

  Stream<List<BodyMeasurementEntry>> watchAll() {
    return (select(bodyMeasurements)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(
                expression: t.measuredAt, mode: OrderingMode.desc)
          ]))
        .watch();
  }

  Future<BodyMeasurementEntry?> latest(MeasurementType type) {
    return (select(bodyMeasurements)
          ..where((t) => t.type.equalsValue(type) & t.deletedAt.isNull())
          ..orderBy([
            (t) => OrderingTerm(
                expression: t.measuredAt, mode: OrderingMode.desc)
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// The entry recorded on the same day as [dayMs], if any. Used to turn a
  /// second log on the same day into an edit rather than a duplicate point.
  Future<BodyMeasurementEntry?> entryOn(MeasurementType type, int dayMs) {
    return (select(bodyMeasurements)
          ..where((t) =>
              t.type.equalsValue(type) &
              t.measuredAt.equals(dayMs) &
              t.deletedAt.isNull())
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> upsert(BodyMeasurementsCompanion entry) {
    final now = DateTime.now().millisecondsSinceEpoch;
    final stamped = entry.updatedAt.present
        ? entry
        : entry.copyWith(updatedAt: Value(now), deletedAt: const Value(null));
    return transaction(() async {
      await into(bodyMeasurements).insertOnConflictUpdate(stamped);
      await db.enqueueOutbox(
          'body_measurements', stamped.id.value, stamped.updatedAt.value);
    });
  }

  Future<void> deleteById(String id) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(bodyMeasurements)..where((t) => t.id.equals(id))).write(
        BodyMeasurementsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await db.enqueueOutbox('body_measurements', id, now);
    });
  }

  Future<void> deleteAll() {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      final active = await all();
      if (active.isEmpty) return;
      await (update(bodyMeasurements)..where((t) => t.deletedAt.isNull())).write(
        BodyMeasurementsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      await db.enqueueOutboxBatch([
        for (final row in active)
          SyncOutboxCompanion.insert(
            entityTable: 'body_measurements',
            rowId: row.id,
            updatedAt: now,
          ),
      ]);
    });
  }
}
