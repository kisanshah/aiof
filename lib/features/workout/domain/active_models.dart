import '../../../core/enums/enums.dart';

/// A logged set inside a live session. Target values act as ghost-text; actual
/// values are committed on completion. PRD 2.3.B.
class ActiveSet {
  ActiveSet({
    required this.id,
    this.setType = SetType.working,
    this.targetReps,
    this.targetWeight,
    this.actualReps,
    this.actualWeight,
    this.isCompleted = false,
    this.completedAt,
  });

  final String id;
  SetType setType;
  int? targetReps;
  double? targetWeight;
  int? actualReps;
  double? actualWeight;
  bool isCompleted;
  int? completedAt;

  /// Effective values used when committing (typed actuals win over the plan).
  int? get effectiveReps => actualReps ?? targetReps;
  double? get effectiveWeight => actualWeight ?? targetWeight;

  double get volume =>
      isCompleted ? (effectiveWeight ?? 0) * (effectiveReps ?? 0) : 0;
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
    List<ActiveSet>? sets,
  }) : sets = sets ?? [];

  final String id;
  String? sourceExerciseId;
  String name;
  Muscle primaryMuscle;
  List<Muscle> secondaryMuscles;
  Equipment equipment;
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
