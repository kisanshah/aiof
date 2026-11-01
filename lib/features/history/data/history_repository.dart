import 'package:injectable/injectable.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/session_dao.dart';
import '../../../core/enums/enums.dart';
import '../../analytics/domain/analytics_math.dart';
import '../domain/history_models.dart';

/// Reads the frozen session graph back out of Drift and derives the summaries
/// the history browser renders. The whole archive is pulled in three queries
/// and joined in memory: personal records are only meaningful against every
/// earlier session, so a filtered or per-session read would have to be
/// re-widened anyway.
@lazySingleton
class HistoryRepository {
  HistoryRepository(this._dao);

  final SessionDao _dao;

  /// Finished sessions inside [filter]'s window, newest first.
  ///
  /// The snapshot is always built over the *whole* archive even when the window
  /// is narrow — personal records are only meaningful against every earlier
  /// session, so the filter is applied after the PR pass, not before it.
  Future<List<WorkoutHistoryEntry>> loadHistory({
    HistoryFilter filter = HistoryFilter.all,
  }) async {
    final snapshot = await _snapshot();
    return [
      for (final session in snapshot.sessions)
        if (filter.matches(session.startedAt)) snapshot.entryFor(session),
    ];
  }

  /// The full breakdown for one session, or null once it has been deleted.
  Future<WorkoutHistoryDetail?> loadDetail(String sessionId) async {
    final snapshot = await _snapshot();
    final session = snapshot.sessionById(sessionId);
    if (session == null) return null;
    return WorkoutHistoryDetail(
      entry: snapshot.entryFor(session),
      exercises: snapshot.exercisesFor(session),
    );
  }

  Future<void> deleteSession(String id) => _dao.deleteSession(id);

  Future<_HistorySnapshot> _snapshot() async {
    final sessions = (await _dao.getAllSessions())
        .where((s) => s.status != SessionStatus.active)
        .toList();
    if (sessions.isEmpty) return _HistorySnapshot.empty;
    final ids = [for (final s in sessions) s.id];
    return _HistorySnapshot.build(
      sessions,
      await _dao.getExercisesForSessions(ids),
      await _dao.getSetsForSessions(ids),
    );
  }
}

/// The joined archive, indexed for repeated lookups. Kept private so the shape
/// of the in-memory join never leaks into the presentation layer.
class _HistorySnapshot {
  const _HistorySnapshot({
    required this.sessions,
    required this.exercisesBySession,
    required this.setsByExercise,
    required this.prNamesBySession,
  });

  factory _HistorySnapshot.build(
    List<WorkoutSession> sessions,
    List<SessionExercise> exercises,
    List<SessionSet> sets,
  ) {
    final exercisesBySession = <String, List<SessionExercise>>{};
    for (final exercise in exercises) {
      (exercisesBySession[exercise.sessionId] ??= []).add(exercise);
    }
    for (final list in exercisesBySession.values) {
      list.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    }

    final setsByExercise = <String, List<SessionSet>>{};
    for (final row in sets) {
      (setsByExercise[row.sessionExerciseId] ??= []).add(row);
    }
    for (final list in setsByExercise.values) {
      list.sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    }

    return _HistorySnapshot(
      sessions: sessions,
      exercisesBySession: exercisesBySession,
      setsByExercise: setsByExercise,
      prNamesBySession:
          _personalRecords(sessions, exercisesBySession, setsByExercise),
    );
  }

  static const _HistorySnapshot empty = _HistorySnapshot(
    sessions: [],
    exercisesBySession: {},
    setsByExercise: {},
    prNamesBySession: {},
  );

  /// Newest first, mirroring the DAO's ordering.
  final List<WorkoutSession> sessions;
  final Map<String, List<SessionExercise>> exercisesBySession;
  final Map<String, List<SessionSet>> setsByExercise;
  final Map<String, List<String>> prNamesBySession;

  WorkoutSession? sessionById(String id) {
    for (final session in sessions) {
      if (session.id == id) return session;
    }
    return null;
  }

  WorkoutHistoryEntry entryFor(WorkoutSession session) {
    final exercises = _exercises(session.id);
    final completedByMuscle = <Muscle, int>{};
    final plannedByMuscle = <Muscle, int>{};
    var volume = 0.0;
    var completedSets = 0;
    var lastSetAt = 0;

    for (final exercise in exercises) {
      for (final row in _sets(exercise.id)) {
        plannedByMuscle.update(exercise.primaryMuscle, (v) => v + 1,
            ifAbsent: () => 1);
        if (!row.isCompleted) continue;
        completedSets++;
        volume += (_weightOf(row) ?? 0) * (_repsOf(row) ?? 0);
        completedByMuscle.update(exercise.primaryMuscle, (v) => v + 1,
            ifAbsent: () => 1);
        if ((row.completedAt ?? 0) > lastSetAt) lastSetAt = row.completedAt!;
      }
    }

    // Discarded sessions have no `completedAt`, so fall back to the last set
    // that was ticked off rather than reporting a zero-length workout.
    final endedAt = session.completedAt ?? (lastSetAt > 0 ? lastSetAt : null);
    final elapsedMs = endedAt == null ? 0 : endedAt - session.startedAt;

    return WorkoutHistoryEntry(
      sessionId: session.id,
      title: session.title,
      startedAt: DateTime.fromMillisecondsSinceEpoch(session.startedAt),
      completedAt: session.completedAt == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(session.completedAt!),
      status: session.status,
      exerciseCount: exercises.length,
      completedSetCount: completedSets,
      totalVolumeKg: volume,
      duration: Duration(milliseconds: elapsedMs < 0 ? 0 : elapsedMs),
      topMuscles: _topMuscles(
        completedByMuscle.isEmpty ? plannedByMuscle : completedByMuscle,
      ),
      prExerciseNames: prNamesBySession[session.id] ?? const [],
    );
  }

  List<HistoryExercise> exercisesFor(WorkoutSession session) {
    final prs = (prNamesBySession[session.id] ?? const <String>[]).toSet();
    return [
      for (final exercise in _exercises(session.id))
        HistoryExercise(
          name: exercise.name,
          primaryMuscle: exercise.primaryMuscle,
          equipment: exercise.equipment,
          tracking: exercise.tracking,
          isPersonalRecord: prs.contains(exercise.name),
          sets: [
            for (final row in _sets(exercise.id))
              HistorySet(
                setType: row.setType,
                isCompleted: row.isCompleted,
                reps: _repsOf(row),
                weightKg: _weightOf(row),
                seconds: _secondsOf(row),
              ),
          ],
        ),
    ];
  }

  List<SessionExercise> _exercises(String sessionId) =>
      exercisesBySession[sessionId] ?? const [];

  List<SessionSet> _sets(String exerciseId) =>
      setsByExercise[exerciseId] ?? const [];

  /// Walks the archive oldest-first, marking each exercise whose best estimated
  /// 1RM in that session beat the running maximum. Only completed sessions take
  /// part, matching how the analytics module defines a "real" lift; the first
  /// appearance of an exercise counts, since there is nothing to beat yet.
  static Map<String, List<String>> _personalRecords(
    List<WorkoutSession> sessions,
    Map<String, List<SessionExercise>> exercisesBySession,
    Map<String, List<SessionSet>> setsByExercise,
  ) {
    final chronological = [...sessions]
      ..sort((a, b) => a.startedAt.compareTo(b.startedAt));
    final bestEver = <String, double>{};
    final result = <String, List<String>>{};

    for (final session in chronological) {
      if (session.status != SessionStatus.completed) continue;

      final bestToday = <String, double>{};
      for (final exercise in exercisesBySession[session.id] ??
          const <SessionExercise>[]) {
        for (final row
            in setsByExercise[exercise.id] ?? const <SessionSet>[]) {
          if (!row.isCompleted) continue;
          final estimate = AnalyticsMath.brzycki1RM(
            _weightOf(row) ?? 0,
            _repsOf(row) ?? 0,
          );
          if (estimate <= 0) continue;
          if (estimate > (bestToday[exercise.name] ?? 0)) {
            bestToday[exercise.name] = estimate;
          }
        }
      }

      final records = <String>[];
      bestToday.forEach((name, estimate) {
        if (estimate > (bestEver[name] ?? 0)) {
          records.add(name);
          bestEver[name] = estimate;
        }
      });
      if (records.isNotEmpty) result[session.id] = records;
    }
    return result;
  }

  static List<Muscle> _topMuscles(Map<Muscle, int> counts) {
    final ranked = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.index.compareTo(b.key.index);
      });
    return [for (final entry in ranked.take(3)) entry.key];
  }

  /// Typed actuals win over the planned targets, as everywhere else that reads
  /// a committed set.
  static double? _weightOf(SessionSet row) =>
      row.actualWeight ?? row.targetWeight;

  static int? _repsOf(SessionSet row) => row.actualReps ?? row.targetReps;

  static int? _secondsOf(SessionSet row) =>
      row.actualSeconds ?? row.targetSeconds;
}
