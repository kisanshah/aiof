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
          ..where((t) =>
              t.status.equalsValue(SessionStatus.active) & t.deletedAt.isNull())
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
              t.startedAt.isSmallerOrEqualValue(endMs) &
              t.deletedAt.isNull())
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
          ..where((t) => t.deletedAt.isNull())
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
          ..where((t) => t.sessionId.isIn(sessionIds) & t.deletedAt.isNull())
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
      ..where(sessionExercises.sessionId.isIn(sessionIds) &
          sessionExercises.deletedAt.isNull() &
          sessionSets.deletedAt.isNull())
      ..orderBy([OrderingTerm(expression: sessionSets.orderIndex)]);
    return query.map((row) => row.readTable(sessionSets)).get();
  }

  Future<List<SessionExercise>> getExercises(String sessionId) {
    return (select(sessionExercises)
          ..where((t) => t.sessionId.equals(sessionId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  Future<List<SessionSet>> getSets(String sessionExerciseId) {
    return (select(sessionSets)
          ..where((t) =>
              t.sessionExerciseId.equals(sessionExerciseId) &
              t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  /// Full write-through of the live session graph (atomic).
  Future<void> saveGraph({
    required WorkoutSessionsCompanion session,
    required List<SessionExercisesCompanion> exercises,
    required List<SessionSetsCompanion> sets,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final sessionTs = session.updatedAt.present ? session.updatedAt.value : now;
    final stampedSession =
        session.copyWith(updatedAt: Value(sessionTs), deletedAt: const Value(null));
    final stampedExercises = [
      for (final e in exercises)
        e.copyWith(
          updatedAt: Value(e.updatedAt.present ? e.updatedAt.value : now),
          deletedAt: const Value(null),
        ),
    ];
    final stampedSets = [
      for (final s in sets)
        s.copyWith(
          updatedAt: Value(s.updatedAt.present ? s.updatedAt.value : now),
          deletedAt: const Value(null),
        ),
    ];

    await transaction(() async {
      final id = stampedSession.id.value;
      final existingExercises = await getExercises(id);
      final existingExIds = [for (final e in existingExercises) e.id];
      final existingSets = existingExIds.isEmpty
          ? const <SessionSet>[]
          : await (select(sessionSets)
                ..where((t) =>
                    t.sessionExerciseId.isIn(existingExIds) &
                    t.deletedAt.isNull()))
              .get();

      final newExIds = {for (final e in stampedExercises) e.id.value};
      final newSetIds = {for (final s in stampedSets) s.id.value};
      final removedExIds = [
        for (final e in existingExercises)
          if (!newExIds.contains(e.id)) e.id,
      ];
      final removedSetIds = [
        for (final s in existingSets)
          if (!newSetIds.contains(s.id)) s.id,
      ];

      await into(workoutSessions).insertOnConflictUpdate(stampedSession);
      if (removedSetIds.isNotEmpty) {
        await (update(sessionSets)..where((t) => t.id.isIn(removedSetIds)))
            .write(SessionSetsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ));
      }
      if (removedExIds.isNotEmpty) {
        await (update(sessionExercises)..where((t) => t.id.isIn(removedExIds)))
            .write(SessionExercisesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ));
      }

      await batch(
          (b) => b.insertAllOnConflictUpdate(sessionExercises, stampedExercises));
      await batch((b) => b.insertAllOnConflictUpdate(sessionSets, stampedSets));

      await db.enqueueOutboxBatch([
        SyncOutboxCompanion.insert(
          entityTable: 'workout_sessions',
          rowId: id,
          updatedAt: sessionTs,
        ),
        for (final e in stampedExercises)
          SyncOutboxCompanion.insert(
            entityTable: 'session_exercises',
            rowId: e.id.value,
            updatedAt: e.updatedAt.value,
          ),
        for (final s in stampedSets)
          SyncOutboxCompanion.insert(
            entityTable: 'session_sets',
            rowId: s.id.value,
            updatedAt: s.updatedAt.value,
          ),
        for (final exId in removedExIds)
          SyncOutboxCompanion.insert(
            entityTable: 'session_exercises',
            rowId: exId,
            updatedAt: now,
          ),
        for (final setId in removedSetIds)
          SyncOutboxCompanion.insert(
            entityTable: 'session_sets',
            rowId: setId,
            updatedAt: now,
          ),
      ]);
    });
  }

  Future<void> updateStatus(
    String id,
    SessionStatus status, {
    int? completedAt,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(workoutSessions)..where((t) => t.id.equals(id))).write(
        WorkoutSessionsCompanion(
          status: Value(status),
          completedAt: Value(completedAt),
          updatedAt: Value(now),
        ),
      );
      await db.enqueueOutbox('workout_sessions', id, now);
    });
  }

  Future<void> deleteSession(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      final exRows = await getExercises(id);
      final exIds = [for (final e in exRows) e.id];
      final setRows = exIds.isEmpty
          ? const <SessionSet>[]
          : await (select(sessionSets)
                ..where((t) =>
                    t.sessionExerciseId.isIn(exIds) & t.deletedAt.isNull()))
              .get();

      if (setRows.isNotEmpty) {
        await (update(sessionSets)
              ..where((t) => t.id.isIn([for (final s in setRows) s.id])))
            .write(SessionSetsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ));
      }
      if (exIds.isNotEmpty) {
        await (update(sessionExercises)..where((t) => t.id.isIn(exIds)))
            .write(SessionExercisesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ));
      }
      await (update(workoutSessions)..where((t) => t.id.equals(id))).write(
        WorkoutSessionsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      await db.enqueueOutboxBatch([
        SyncOutboxCompanion.insert(
          entityTable: 'workout_sessions',
          rowId: id,
          updatedAt: now,
        ),
        for (final exId in exIds)
          SyncOutboxCompanion.insert(
            entityTable: 'session_exercises',
            rowId: exId,
            updatedAt: now,
          ),
        for (final s in setRows)
          SyncOutboxCompanion.insert(
            entityTable: 'session_sets',
            rowId: s.id,
            updatedAt: now,
          ),
      ]);
    });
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
          sessionExercises.deletedAt.isNull() &
          sessionSets.deletedAt.isNull() &
          sessionSets.isCompleted.equals(true));
    return query.map((row) => row.readTable(sessionSets)).get();
  }
}
