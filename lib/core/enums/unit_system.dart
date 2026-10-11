/// Measurement system used for *display*. Everything is persisted in metric
/// (kg / cm) — conversion happens only at the presentation boundary so the
/// stored data stays comparable regardless of what the user is looking at.
enum UnitSystem {
  metric,
  imperial;

  String get label => switch (this) {
        UnitSystem.metric => 'Metric',
        UnitSystem.imperial => 'Imperial',
      };

  String get description => switch (this) {
        UnitSystem.metric => 'Kilograms · centimetres',
        UnitSystem.imperial => 'Pounds · inches',
      };

  /// Suffix for weights (plate load, bodyweight, volume).
  String get weightUnit => switch (this) {
        UnitSystem.metric => 'kg',
        UnitSystem.imperial => 'lb',
      };

  /// Suffix for body-part circumferences and height.
  String get lengthUnit => switch (this) {
        UnitSystem.metric => 'cm',
        UnitSystem.imperial => 'in',
      };

  static const double _lbPerKg = 2.20462262;
  static const double _inPerCm = 0.393700787;

  /// Metric storage value → the number shown to the user.
  double toDisplayWeight(double kg) =>
      this == UnitSystem.metric ? kg : kg * _lbPerKg;

  /// A number typed by the user → the metric value to persist.
  double toStorageWeight(double value) =>
      this == UnitSystem.metric ? value : value / _lbPerKg;

  double toDisplayLength(double cm) =>
      this == UnitSystem.metric ? cm : cm * _inPerCm;

  double toStorageLength(double value) =>
      this == UnitSystem.metric ? value : value / _inPerCm;
}
