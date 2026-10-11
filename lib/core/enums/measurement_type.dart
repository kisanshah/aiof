/// What a body-measurement entry records. Values are always stored metric:
/// [MeasurementUnit.weight] → kg, [MeasurementUnit.length] → cm,
/// [MeasurementUnit.percent] → %.
enum MeasurementUnit { weight, length, percent }

enum MeasurementType {
  bodyweight,
  bodyFat,
  neck,
  shoulders,
  chest,
  waist,
  hips,
  leftArm,
  rightArm,
  leftThigh,
  rightThigh,
  leftCalf,
  rightCalf;

  String get label => switch (this) {
        MeasurementType.bodyweight => 'Bodyweight',
        MeasurementType.bodyFat => 'Body fat',
        MeasurementType.neck => 'Neck',
        MeasurementType.shoulders => 'Shoulders',
        MeasurementType.chest => 'Chest',
        MeasurementType.waist => 'Waist',
        MeasurementType.hips => 'Hips',
        MeasurementType.leftArm => 'Left arm',
        MeasurementType.rightArm => 'Right arm',
        MeasurementType.leftThigh => 'Left thigh',
        MeasurementType.rightThigh => 'Right thigh',
        MeasurementType.leftCalf => 'Left calf',
        MeasurementType.rightCalf => 'Right calf',
      };

  MeasurementUnit get unit => switch (this) {
        MeasurementType.bodyweight => MeasurementUnit.weight,
        MeasurementType.bodyFat => MeasurementUnit.percent,
        _ => MeasurementUnit.length,
      };

  /// Whether a *decrease* over time is the desirable direction. Drives the
  /// green/red tint on the delta chips.
  bool get lowerIsBetter =>
      this == MeasurementType.bodyFat || this == MeasurementType.waist;

  /// The subset surfaced by default on the Body page; the rest are opt-in.
  static const List<MeasurementType> primary = [
    MeasurementType.bodyweight,
    MeasurementType.bodyFat,
    MeasurementType.waist,
    MeasurementType.chest,
  ];
}
