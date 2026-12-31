import 'package:drift/drift.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../tables.dart';

part 'analytics_dao.g.dart';

/// A completed set flattened together with its snapshot exercise + session
/// timing — the raw grain the analytics repository aggregates over.
class CompletedSetRow {
  const CompletedSetRow({
    required this.exerciseName,
    required this.sourceExerciseId,
    required this.primaryMuscle,
    required this.secondaryMuscles,
    required this.weight,
    required this.reps,
    required this.completedAt,
  });

  final String exerciseName;
  final String? sourceExerciseId;
  final Muscle primaryMuscle;
  final List<Muscle> secondaryMuscles;
  final double? weight;
  final int? reps;
  final int? completedAt;

  double get volume => (weight ?? 0) * (reps ?? 0);
}

@DriftAccessor(tables: [WorkoutSessions, SessionExercises, SessionSets])
class AnalyticsDao extends DatabaseAccessor<AppDatabase>
    with _$AnalyticsDaoMixin {
  AnalyticsDao(super.db);

  /// Completed sets from completed sessions, optionally since [sinceMs].
  Future<List<CompletedSetRow>> completedSets({int? sinceMs}) async {
    final query = select(sessionSets).join([
      innerJoin(sessionExercises,
          sessionExercises.id.equalsExp(sessionSets.sessionExerciseId)),
      innerJoin(workoutSessions,
          workoutSessions.id.equalsExp(sessionExercises.sessionId)),
    ])
      ..where(sessionSets.isCompleted.equals(true) &
          sessionSets.deletedAt.isNull() &
          sessionExercises.deletedAt.isNull() &
          workoutSessions.deletedAt.isNull() &
          workoutSessions.status.equalsValue(SessionStatus.completed));
    if (sinceMs != null) {
      query.where(workoutSessions.completedAt.isBiggerOrEqualValue(sinceMs));
    }

    final rows = await query.get();
    return rows.map((row) {
      final set = row.readTable(sessionSets);
      final exercise = row.readTable(sessionExercises);
      final session = row.readTable(workoutSessions);
      return CompletedSetRow(
        exerciseName: exercise.name,
        sourceExerciseId: exercise.sourceExerciseId,
        primaryMuscle: exercise.primaryMuscle,
        secondaryMuscles: exercise.secondaryMuscles,
        weight: set.actualWeight ?? set.targetWeight,
        reps: set.actualReps ?? set.targetReps,
        completedAt: set.completedAt ?? session.completedAt,
      );
    }).toList();
  }

  /// `completedAt` timestamps of completed sessions since [sinceMs].
  Future<List<int>> completedSessionTimes({int? sinceMs}) async {
    final query = select(workoutSessions)
      ..where((t) =>
          t.status.equalsValue(SessionStatus.completed) &
          t.deletedAt.isNull());
    if (sinceMs != null) {
      query.where((t) => t.completedAt.isBiggerOrEqualValue(sinceMs));
    }
    final rows = await query.get();
    return rows.map((r) => r.completedAt).whereType<int>().toList();
  }
}
