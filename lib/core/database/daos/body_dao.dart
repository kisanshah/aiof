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
          ..where((t) => t.type.equalsValue(type))
          ..orderBy([(t) => OrderingTerm(expression: t.measuredAt)]))
        .get();
  }

  Stream<List<BodyMeasurementEntry>> watchHistory(MeasurementType type) {
    return (select(bodyMeasurements)
          ..where((t) => t.type.equalsValue(type))
          ..orderBy([(t) => OrderingTerm(expression: t.measuredAt)]))
        .watch();
  }

  /// All entries across every type, newest first — backs the combined log list.
  Future<List<BodyMeasurementEntry>> all() {
    return (select(bodyMeasurements)
          ..orderBy([
            (t) => OrderingTerm(
                expression: t.measuredAt, mode: OrderingMode.desc)
          ]))
        .get();
  }

  Stream<List<BodyMeasurementEntry>> watchAll() {
    return (select(bodyMeasurements)
          ..orderBy([
            (t) => OrderingTerm(
                expression: t.measuredAt, mode: OrderingMode.desc)
          ]))
        .watch();
  }

  Future<BodyMeasurementEntry?> latest(MeasurementType type) {
    return (select(bodyMeasurements)
          ..where((t) => t.type.equalsValue(type))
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
          ..where((t) => t.type.equalsValue(type) & t.measuredAt.equals(dayMs))
          ..limit(1))
        .getSingleOrNull();
  }

  Future<void> upsert(BodyMeasurementsCompanion entry) {
    return into(bodyMeasurements).insertOnConflictUpdate(entry);
  }

  Future<void> deleteById(String id) {
    return (delete(bodyMeasurements)..where((t) => t.id.equals(id))).go();
  }

  Future<void> deleteAll() => delete(bodyMeasurements).go();
}
