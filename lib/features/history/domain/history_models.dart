import 'package:equatable/equatable.dart';

import '../../../core/enums/enums.dart';
import '../../analytics/domain/analytics_math.dart';

/// How far back the browser reaches. Active sessions are never part of history
/// — they still belong to the live workout engine.
///
/// This filters by *date*, not status: discarding a workout deletes its row
/// outright (see `WorkoutRepository.discard`), so a status filter would only
/// ever offer one non-empty option.
enum HistoryFilter {
  month,
  quarter,
  year,
  all;

  String get label => switch (this) {
        HistoryFilter.month => '30D',
        HistoryFilter.quarter => '3M',
        HistoryFilter.year => '1Y',
        HistoryFilter.all => 'All',
      };

  /// Window length, or null for the whole archive.
  int? get days => switch (this) {
        HistoryFilter.month => 30,
        HistoryFilter.quarter => 90,
        HistoryFilter.year => 365,
        HistoryFilter.all => null,
      };

  /// Whether a session that started at [startedAtMs] falls inside the window.
  bool matches(int startedAtMs, {DateTime? now}) {
    final window = days;
    if (window == null) return true;
    final cutoff = (now ?? DateTime.now()).subtract(Duration(days: window));
    return startedAtMs >= cutoff.millisecondsSinceEpoch;
  }
}

/// One logged set flattened out of the persisted session graph. Weights stay in
/// kilograms — the unit preference is applied at the render boundary only.
class HistorySet extends Equatable {
  const HistorySet({
    required this.setType,
    required this.isCompleted,
    this.reps,
    this.weightKg,
  });

  final SetType setType;
  final bool isCompleted;
  final int? reps;
  final double? weightKg;

  /// Planned-but-skipped rows are worth nothing; counting them would inflate
  /// every summary the history screen shows.
  double get volumeKg => isCompleted ? (weightKg ?? 0) * (reps ?? 0) : 0;

  double get estimatedOneRm =>
      isCompleted ? AnalyticsMath.brzycki1RM(weightKg ?? 0, reps ?? 0) : 0;

  @override
  List<Object?> get props => [setType, isCompleted, reps, weightKg];
}

/// A frozen exercise inside a past session together with the rows logged
/// against it.
class HistoryExercise extends Equatable {
  const HistoryExercise({
    required this.name,
    required this.primaryMuscle,
    required this.equipment,
    required this.sets,
    this.isPersonalRecord = false,
  });

  final String name;
  final Muscle primaryMuscle;
  final Equipment equipment;
  final List<HistorySet> sets;
  final bool isPersonalRecord;

  double get volumeKg => sets.fold<double>(0, (sum, s) => sum + s.volumeKg);

  int get completedSetCount => sets.where((s) => s.isCompleted).length;

  /// The row with the highest estimated 1RM — the one that represents the day.
  HistorySet? get bestSet {
    HistorySet? best;
    for (final s in sets) {
      if (!s.isCompleted) continue;
      if (best == null || s.estimatedOneRm > best.estimatedOneRm) best = s;
    }
    return best;
  }

  @override
  List<Object?> get props =>
      [name, primaryMuscle, equipment, sets, isPersonalRecord];
}

/// Row-level summary of a finished session — everything the history list needs
/// without touching the exercise graph again.
class WorkoutHistoryEntry extends Equatable {
  const WorkoutHistoryEntry({
    required this.sessionId,
    required this.title,
    required this.startedAt,
    required this.status,
    required this.exerciseCount,
    required this.completedSetCount,
    required this.totalVolumeKg,
    required this.duration,
    this.completedAt,
    this.topMuscles = const [],
    this.prExerciseNames = const [],
  });

  final String sessionId;
  final String title;
  final DateTime startedAt;
  final DateTime? completedAt;
  final SessionStatus status;
  final int exerciseCount;
  final int completedSetCount;
  final double totalVolumeKg;
  final Duration duration;

  /// Up to three muscles, ranked by how many sets hit them that day.
  final List<Muscle> topMuscles;

  /// Exercises whose best estimated 1RM in this session beat every earlier one.
  final List<String> prExerciseNames;

  bool get hasPersonalRecord => prExerciseNames.isNotEmpty;

  @override
  List<Object?> get props => [
        sessionId,
        title,
        startedAt,
        completedAt,
        status,
        exerciseCount,
        completedSetCount,
        totalVolumeKg,
        duration,
        topMuscles,
        prExerciseNames,
      ];
}

/// A session summary expanded with its full exercise/set breakdown.
class WorkoutHistoryDetail extends Equatable {
  const WorkoutHistoryDetail({required this.entry, required this.exercises});

  final WorkoutHistoryEntry entry;
  final List<HistoryExercise> exercises;

  @override
  List<Object?> get props => [entry, exercises];
}
