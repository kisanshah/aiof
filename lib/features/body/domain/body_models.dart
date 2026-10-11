import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../../../core/enums/enums.dart';

/// A single measurement sample. [valueMetric] is always the stored unit
/// (kg / cm / %) — conversion happens at the display boundary so history stays
/// comparable when the user flips unit systems.
class MeasurementPoint extends Equatable {
  const MeasurementPoint({
    required this.id,
    required this.type,
    required this.valueMetric,
    required this.day,
    this.note,
  });

  final String id;
  final MeasurementType type;
  final double valueMetric;

  /// Local midnight of the day being recorded — one point per day per type.
  final DateTime day;
  final String? note;

  @override
  List<Object?> get props => [id, type, valueMetric, day, note];
}

/// One measurement type's history plus the trend figures the UI reads off it.
/// Every derived getter is nullable so an untracked type needs no special
/// casing at the call site.
class MeasurementSeries extends Equatable {
  const MeasurementSeries({required this.type, this.points = const []});

  final MeasurementType type;

  /// Oldest → newest, which is also chart-drawing order.
  final List<MeasurementPoint> points;

  bool get isEmpty => points.isEmpty;

  bool get isNotEmpty => points.isNotEmpty;

  MeasurementPoint? get latest => points.isEmpty ? null : points.last;

  MeasurementPoint? get first => points.isEmpty ? null : points.first;

  /// Net movement across the whole series (latest − first).
  double? get delta =>
      points.isEmpty ? null : points.last.valueMetric - points.first.valueMetric;

  /// Movement across the trailing 30 days of *logged* data. Anchored on the
  /// most recent sample rather than today so a series the user paused still
  /// reports its last real movement instead of collapsing to null.
  double? get deltaOverLast30Days {
    if (points.isEmpty) return null;
    final anchor = points.last;
    final cutoff = anchor.day.subtract(const Duration(days: 30));
    final baseline = points.firstWhere(
      (p) => !p.day.isBefore(cutoff),
      orElse: () => anchor,
    );
    return anchor.valueMetric - baseline.valueMetric;
  }

  double? get min => points.isEmpty
      ? null
      : points.map((p) => p.valueMetric).reduce(math.min);

  double? get max => points.isEmpty
      ? null
      : points.map((p) => p.valueMetric).reduce(math.max);

  @override
  List<Object?> get props => [type, points];
}

/// Trailing window applied to a series before charting.
enum BodyRange {
  month,
  quarter,
  halfYear,
  year,
  all;

  String get label => switch (this) {
        BodyRange.month => '30D',
        BodyRange.quarter => '3M',
        BodyRange.halfYear => '6M',
        BodyRange.year => '1Y',
        BodyRange.all => 'All',
      };

  /// Days of history to keep; `null` means no cut-off.
  int? get days => switch (this) {
        BodyRange.month => 30,
        BodyRange.quarter => 90,
        BodyRange.halfYear => 180,
        BodyRange.year => 365,
        BodyRange.all => null,
      };
}

/// The display-boundary conversions for a measurement type. Keeping them on the
/// enum means no screen has to remember which types are weights and which are
/// circumferences — and that body fat is a bare percentage either way.
extension MeasurementDisplayX on MeasurementType {
  String unitSuffix(UnitSystem units) => switch (unit) {
        MeasurementUnit.weight => units.weightUnit,
        MeasurementUnit.length => units.lengthUnit,
        MeasurementUnit.percent => '%',
      };

  /// Stored metric value → the number to render.
  double toDisplay(UnitSystem units, double metric) => switch (unit) {
        MeasurementUnit.weight => units.toDisplayWeight(metric),
        MeasurementUnit.length => units.toDisplayLength(metric),
        MeasurementUnit.percent => metric,
      };

  /// A number typed by the user → the metric value to persist.
  double toMetric(UnitSystem units, double entered) => switch (unit) {
        MeasurementUnit.weight => units.toStorageWeight(entered),
        MeasurementUnit.length => units.toStorageLength(entered),
        MeasurementUnit.percent => entered,
      };
}
