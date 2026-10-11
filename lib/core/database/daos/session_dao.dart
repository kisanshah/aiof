import 'package:drift/drift.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../tables.dart';

part 'session_dao.g.dart';

@DriftAccessor(tables: [WorkoutSessions, SessionExercises, SessionSets])
class SessionDao extends DatabaseAccessor<AppDatabase> with _$SessionDaoMixin {
  SessionDao(super.db);

  /// The current in-progress session, if any (most recent active).
  Future<WorkoutSession?> getActiveSession() {
    return (select(workoutSessions)
          ..where((t) => t.status.equalsValue(SessionStatus.active))
          ..orderBy([
            (t) => OrderingTerm(expression: t.startedAt, mode: OrderingMode.desc)
          ])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Returns workout sessions started between [startMs] and [endMs].
  Future<List<WorkoutSession>> getSessionsBetween(int startMs, int endMs) {
    return (select(workoutSessions)
          ..where((t) =>
              t.startedAt.isBiggerOrEqualValue(startMs) &
              t.startedAt.isSmallerOrEqualValue(endMs))
          ..orderBy([
            (t) => OrderingTerm(expression: t.startedAt, mode: OrderingMode.desc)
          ]))
        .get();
  }

  /// Every session ever recorded, newest first — the grain the history
  /// browser reads (it filters by status in memory because personal records
  /// have to be derived across the whole archive anyway).
  Future<List<WorkoutSession>> getAllSessions() {
    return (select(workoutSessions)
          ..orderBy([
            (t) => OrderingTerm(expression: t.startedAt, mode: OrderingMode.desc)
          ]))
        .get();
  }

  /// Snapshot exercises for many sessions in a single read, so building a
  /// history list never degrades into one query per session.
  Future<List<SessionExercise>> getExercisesForSessions(
    List<String> sessionIds,
  ) {
    if (sessionIds.isEmpty) return Future.value(const []);
    return (select(sessionExercises)
          ..where((t) => t.sessionId.isIn(sessionIds))
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  /// Every logged set belonging to [sessionIds], reached through their
  /// snapshot exercises.
  Future<List<SessionSet>> getSetsForSessions(List<String> sessionIds) {
    if (sessionIds.isEmpty) return Future.value(const []);
    final query = select(sessionSets).join([
      innerJoin(
        sessionExercises,
        sessionExercises.id.equalsExp(sessionSets.sessionExerciseId),
      ),
    ])
      ..where(sessionExercises.sessionId.isIn(sessionIds))
      ..orderBy([OrderingTerm(expression: sessionSets.orderIndex)]);
    return query.map((row) => row.readTable(sessionSets)).get();
  }

  Future<List<SessionExercise>> getExercises(String sessionId) {
    return (select(sessionExercises)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  Future<List<SessionSet>> getSets(String sessionExerciseId) {
    return (select(sessionSets)
          ..where((t) => t.sessionExerciseId.equals(sessionExerciseId))
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  /// Full write-through of the live session graph (atomic).
  Future<void> saveGraph({
    required WorkoutSessionsCompanion session,
    required List<SessionExercisesCompanion> exercises,
    required List<SessionSetsCompanion> sets,
  }) async {
    await transaction(() async {
      final id = session.id.value;
      await into(workoutSessions).insertOnConflictUpdate(session);
      await (delete(sessionExercises)..where((t) => t.sessionId.equals(id)))
          .go();
      await batch((b) => b.insertAll(sessionExercises, exercises));
      await batch((b) => b.insertAll(sessionSets, sets));
    });
  }

  Future<void> updateStatus(
    String id,
    SessionStatus status, {
    int? completedAt,
  }) {
    return (update(workoutSessions)..where((t) => t.id.equals(id))).write(
      WorkoutSessionsCompanion(
        status: Value(status),
        completedAt: Value(completedAt),
      ),
    );
  }

  Future<void> deleteSession(String id) {
    return (delete(workoutSessions)..where((t) => t.id.equals(id))).go();
  }

  /// Completed session sets for a source exercise (for detail-sheet history / analytics).
  Future<List<SessionSet>> completedSetsForExercise(String sourceExerciseId) {
    final query = select(sessionSets).join([
      innerJoin(
        sessionExercises,
        sessionExercises.id.equalsExp(sessionSets.sessionExerciseId),
      ),
    ])
      ..where(sessionExercises.sourceExerciseId.equals(sourceExerciseId) &
          sessionSets.isCompleted.equals(true));
    return query.map((row) => row.readTable(sessionSets)).get();
  }
}
