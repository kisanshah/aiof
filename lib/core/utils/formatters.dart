import '../enums/enums.dart';

/// Shared value formatters.
abstract final class Formatters {
  /// Renders a weight without a trailing `.0` (e.g. 20.0 → "20", 22.5 → "22.5").
  static String weight(double? value) {
    if (value == null) return '';
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  /// Trims a double to at most [decimals] places with no trailing zeros.
  static String decimal(double value, {int decimals = 1}) {
    final fixed = value.toStringAsFixed(decimals);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// HH:MM:SS (or MM:SS under an hour) for stopwatch/duration display.
  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    String two(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }

  /// Human duration for summaries: "1h 12m", "48m", "< 1m".
  static String compactDuration(Duration d) {
    if (d.inMinutes < 1) return '< 1m';
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  /// A metric weight (kg) rendered in [units], without a suffix.
  static String weightIn(UnitSystem units, double? kg, {int decimals = 1}) {
    if (kg == null) return '—';
    return decimal(units.toDisplayWeight(kg), decimals: decimals);
  }

  /// A metric weight (kg) rendered in [units], with the unit suffix.
  static String weightWithUnit(UnitSystem units, double? kg,
      {int decimals = 1}) {
    if (kg == null) return '—';
    return '${weightIn(units, kg, decimals: decimals)} ${units.weightUnit}';
  }

  /// One logged set rendered for the way its exercise is measured: "60 kg × 8"
  /// for weighted work, "12 reps" for bodyweight, "01:30" for a hold. Without
  /// the tracking mode a plank reads as "— × 0", which is how the history
  /// screens used to show one.
  static String setValue(
    UnitSystem units,
    TrackingType tracking, {
    double? weightKg,
    int? reps,
    int? seconds,
  }) {
    return switch (tracking) {
      TrackingType.weightReps =>
        '${weightWithUnit(units, weightKg)} × ${reps ?? '—'}',
      TrackingType.repsOnly => reps == null ? '—' : '$reps reps',
      TrackingType.timed =>
        seconds == null ? '—' : duration(Duration(seconds: seconds)),
    };
  }

  /// The per-exercise total that matches its tracking mode — volume only means
  /// something when there is weight on the bar.
  static String setTotal(
    UnitSystem units,
    TrackingType tracking, {
    required double volumeKg,
    required int reps,
    required int seconds,
  }) {
    return switch (tracking) {
      TrackingType.weightReps => weightWithUnit(units, volumeKg, decimals: 0),
      TrackingType.repsOnly => '$reps reps',
      TrackingType.timed => duration(Duration(seconds: seconds)),
    };
  }

  /// A metric length (cm) rendered in [units], with the unit suffix.
  static String lengthWithUnit(UnitSystem units, double? cm,
      {int decimals = 1}) {
    if (cm == null) return '—';
    return '${decimal(units.toDisplayLength(cm), decimals: decimals)} '
        '${units.lengthUnit}';
  }

  /// Large volume figures: 12_450 → "12.5k", 1_240_000 → "1.2M".
  static String compactNumber(num value) {
    final v = value.abs();
    if (v >= 1000000) return '${decimal(value / 1000000)}M';
    if (v >= 10000) return '${decimal(value / 1000)}k';
    return value.round().toString();
  }

  /// A signed delta for trend chips: "+2.4", "-0.8", "0".
  static String signedDelta(double value, {int decimals = 1}) {
    if (value == 0) return '0';
    final body = decimal(value.abs(), decimals: decimals);
    return value > 0 ? '+$body' : '-$body';
  }
}
