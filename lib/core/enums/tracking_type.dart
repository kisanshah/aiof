import 'equipment.dart';

/// How an exercise's sets are measured inside a routine or a live session.
///
/// This is distinct from [SetType] (which classifies a set as warmup/working/…)
/// — it decides which inputs a set row shows: weight+reps, reps only (e.g.
/// bodyweight squats, pull-ups) or a duration (e.g. plank, dead hang).
enum TrackingType {
  weightReps,
  repsOnly,
  timed;

  String get label => switch (this) {
        TrackingType.weightReps => 'Weight & reps',
        TrackingType.repsOnly => 'Reps only',
        TrackingType.timed => 'Time',
      };

  /// Short label for compact chips / column headers.
  String get shortLabel => switch (this) {
        TrackingType.weightReps => 'Weight',
        TrackingType.repsOnly => 'Reps',
        TrackingType.timed => 'Time',
      };

  bool get hasWeight => this == TrackingType.weightReps;
  bool get hasReps =>
      this == TrackingType.weightReps || this == TrackingType.repsOnly;
  bool get isTimed => this == TrackingType.timed;

  /// A sensible starting mode when an exercise is first added to a routine:
  /// bodyweight movements track reps only, everything else weight + reps.
  /// (Timed is always an explicit choice — nothing is timed by default.)
  static TrackingType defaultFor(Equipment equipment) =>
      equipment == Equipment.bodyweight
          ? TrackingType.repsOnly
          : TrackingType.weightReps;
}
