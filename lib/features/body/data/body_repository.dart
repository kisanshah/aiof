import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/body_dao.dart';
import '../../../core/enums/enums.dart';
import '../domain/body_models.dart';

/// Turns the flat `body_measurements` rows into chart-ready [MeasurementSeries]
/// and owns the day-collapsing rule: a day holds at most one entry per type, so
/// re-logging the same day edits that row instead of stacking duplicates.
@lazySingleton
class BodyRepository {
  BodyRepository(this._dao, this._uuid);

  final BodyDao _dao;
  final Uuid _uuid;

  Future<MeasurementSeries> series(
    MeasurementType type, {
    BodyRange range = BodyRange.all,
  }) async {
    final rows = await _dao.history(type);
    return MeasurementSeries(type: type, points: _points(rows, range));
  }

  /// Every type in one pass — the Body page needs all of them to render the
  /// summary cards and the type picker without a query per chip.
  Future<Map<MeasurementType, MeasurementSeries>> allSeries({
    BodyRange range = BodyRange.all,
  }) async {
    final rows = await _dao.all();
    final byType = <MeasurementType, List<BodyMeasurementEntry>>{};
    for (final row in rows) {
      (byType[row.type] ??= <BodyMeasurementEntry>[]).add(row);
    }
    return {
      for (final type in MeasurementType.values)
        type: MeasurementSeries(
          type: type,
          points: _points(byType[type] ?? const [], range),
        ),
    };
  }

  Future<void> log({
    required MeasurementType type,
    required double valueMetric,
    DateTime? day,
    String? note,
  }) async {
    final d = day ?? DateTime.now();
    final midnight = DateTime(d.year, d.month, d.day);
    final dayMs = midnight.millisecondsSinceEpoch;
    final existing = await _dao.entryOn(type, dayMs);

    await _dao.upsert(
      BodyMeasurementsCompanion.insert(
        id: existing?.id ?? _uuid.v4(),
        type: type,
        value: valueMetric,
        note: Value(note),
        measuredAt: dayMs,
      ),
    );
  }

  Future<void> delete(String id) => _dao.deleteById(id);

  /// Feeds the diet module's TDEE inputs, which expect kilograms.
  Future<double?> latestBodyweightKg() async {
    final row = await _dao.latest(MeasurementType.bodyweight);
    return row?.value;
  }

  List<MeasurementPoint> _points(
    List<BodyMeasurementEntry> rows,
    BodyRange range,
  ) {
    final days = range.days;
    final now = DateTime.now();
    final int cutoff = days == null
        ? 0
        : DateTime(now.year, now.month, now.day)
            .subtract(Duration(days: days))
            .millisecondsSinceEpoch;

    final windowed = rows.where((r) => r.measuredAt >= cutoff).toList()
      ..sort((a, b) => a.measuredAt.compareTo(b.measuredAt));

    return [
      for (final row in windowed)
        MeasurementPoint(
          id: row.id,
          type: row.type,
          valueMetric: row.value,
          day: DateTime.fromMillisecondsSinceEpoch(row.measuredAt),
          note: row.note,
        ),
    ];
  }
}
