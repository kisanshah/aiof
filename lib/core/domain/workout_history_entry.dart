import 'package:equatable/equatable.dart';

import '../enums/enums.dart';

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
