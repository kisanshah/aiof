import '../../../core/enums/enums.dart';

/// A logged set inside a live session. Target values act as ghost-text; actual
/// values are committed on completion. PRD 2.3.B.
class ActiveSet {
  ActiveSet({
    required this.id,
    this.setType = SetType.working,
    this.targetReps,
    this.targetWeight,
    this.targetSeconds,
    this.actualReps,
    this.actualWeight,
    this.actualSeconds,
    this.isCompleted = false,
    this.completedAt,
  });

  final String id;
  SetType setType;
  int? targetReps;
  double? targetWeight;
  int? targetSeconds;
  int? actualReps;
  double? actualWeight;
  int? actualSeconds;
  bool isCompleted;
  int? completedAt;

  /// Effective values used when committing (typed actuals win over the plan).
  int? get effectiveReps => actualReps ?? targetReps;
  double? get effectiveWeight => actualWeight ?? targetWeight;
  int? get effectiveSeconds => actualSeconds ?? targetSeconds;

  double get volume =>
      isCompleted ? (effectiveWeight ?? 0) * (effectiveReps ?? 0) : 0;

  /// Whether the set has the inputs its [tracking] mode requires, so it can be
  /// marked complete. A planned target counts (it commits on completion).
  bool isLoggable(TrackingType tracking) {
    if (tracking.isTimed) return (effectiveSeconds ?? 0) > 0;
    if (tracking.hasWeight && effectiveWeight == null) return false;
    if (tracking.hasReps && effectiveReps == null) return false;
    return true;
  }
}

/// A frozen exercise inside a live session (identity snapshotted at start).
class ActiveExercise {
  ActiveExercise({
    required this.id,
    this.sourceExerciseId,
    required this.name,
    required this.primaryMuscle,
    this.secondaryMuscles = const [],
    required this.equipment,
    this.tracking = TrackingType.weightReps,
    List<ActiveSet>? sets,
  }) : sets = sets ?? [];

  final String id;
  String? sourceExerciseId;
  String name;
  Muscle primaryMuscle;
  List<Muscle> secondaryMuscles;
  Equipment equipment;

  /// How this exercise's sets are measured.
  TrackingType tracking;
  List<ActiveSet> sets;

  MuscleCategory get category => primaryMuscle.category;
  int get completedSets => sets.where((s) => s.isCompleted).length;
  bool get allDone => sets.isNotEmpty && sets.every((s) => s.isCompleted);
}

/// The live workout session — an independent, mutable snapshot cloned from a
/// template (or a blank Quick Start). Never references the master template/
/// exercise rows for its data, honouring the immutable-snapshot rule.
class ActiveSession {
  ActiveSession({
    required this.id,
    required this.title,
    this.templateId,
    required this.startedAt,
    this.status = SessionStatus.active,
    this.completedAt,
    List<ActiveExercise>? exercises,
  }) : exercises = exercises ?? [];

  final String id;
  String title;
  String? templateId;
  int startedAt;
  SessionStatus status;
  int? completedAt;
  List<ActiveExercise> exercises;

  int get completedSetCount =>
      exercises.fold(0, (sum, e) => sum + e.completedSets);

  int get totalSetCount => exercises.fold(0, (sum, e) => sum + e.sets.length);

  /// The first not-yet-completed set across all exercises, in order — the one
  /// the live screen points at and the bottom bar acts on. Null when every set
  /// is done (or there are none).
  ActiveSet? get currentSet {
    for (final e in exercises) {
      for (final s in e.sets) {
        if (!s.isCompleted) return s;
      }
    }
    return null;
  }

  /// The exercise owning [currentSet].
  ActiveExercise? get currentExercise {
    for (final e in exercises) {
      for (final s in e.sets) {
        if (!s.isCompleted) return e;
      }
    }
    return null;
  }

  bool get allSetsDone =>
      totalSetCount > 0 && completedSetCount == totalSetCount;

  double get totalVolume => exercises.fold(
        0.0,
        (sum, e) => sum + e.sets.fold(0.0, (a, s) => a + s.volume),
      );

  /// Timestamp of the most recently completed set (used by stale recovery to
  /// set an accurate `completedAt` without corrupting duration metrics).
  int? get lastCompletedAt {
    int? max;
    for (final e in exercises) {
      for (final s in e.sets) {
        if (s.isCompleted && s.completedAt != null) {
          if (max == null || s.completedAt! > max) max = s.completedAt;
        }
      }
    }
    return max;
  }
}
