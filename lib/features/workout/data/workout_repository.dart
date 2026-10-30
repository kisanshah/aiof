import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/exercise_dao.dart';
import '../../../core/database/daos/session_dao.dart';
import '../../../core/database/daos/template_dao.dart';
import '../../../core/enums/enums.dart';
import '../domain/active_models.dart';

/// Owns the lifecycle of live workout sessions: snapshot cloning, write-through
/// persistence, restore-on-launch, finish/discard, and Sync to Plan.
@lazySingleton
class WorkoutRepository {
  WorkoutRepository(
    this._sessionDao,
    this._templateDao,
    this._exerciseDao,
    this._uuid,
  );

  final SessionDao _sessionDao;
  final TemplateDao _templateDao;
  final ExerciseDao _exerciseDao;
  final Uuid _uuid;

  int get _now => DateTime.now().millisecondsSinceEpoch;

  /// Deep-clones a template's exercises + target sets into a frozen session.
  Future<ActiveSession> startFromTemplate(String templateId) async {
    final template = await _templateDao.getTemplate(templateId);
    final templateExercises = await _templateDao.getExercises(templateId);
    final masters = await _exerciseDao
        .getByIds(templateExercises.map((e) => e.exerciseId).toList());
    final masterById = {for (final m in masters) m.id: m};

    final session = ActiveSession(
      id: _uuid.v4(),
      title: template?.title ?? 'Workout',
      templateId: templateId,
      startedAt: _now,
    );

    for (final te in templateExercises) {
      final master = masterById[te.exerciseId];
      if (master == null) continue;
      final sets = await _templateDao.getSets(te.id);
      session.exercises.add(
        ActiveExercise(
          id: _uuid.v4(),
          sourceExerciseId: master.id,
          name: master.name,
          primaryMuscle: master.primaryMuscle,
          secondaryMuscles: master.secondaryMuscles,
          equipment: master.equipment,
          tracking: te.tracking,
          sets: sets
              .map((s) => ActiveSet(
                    id: _uuid.v4(),
                    setType: s.setType,
                    targetReps: s.targetReps,
                    targetWeight: s.targetWeight,
                    targetSeconds: s.targetSeconds,
                  ))
              .toList(),
        ),
      );
    }

    await persist(session);
    return session;
  }

  /// Starts a blank, unstructured session.
  Future<ActiveSession> startQuickStart() async {
    final session = ActiveSession(
      id: _uuid.v4(),
      title: 'Quick Start',
      startedAt: _now,
    );
    await persist(session);
    return session;
  }

  /// Restores the in-progress session (if any) from disk on launch.
  Future<ActiveSession?> restoreActive() async {
    final row = await _sessionDao.getActiveSession();
    if (row == null) return null;
    final exerciseRows = await _sessionDao.getExercises(row.id);
    final exercises = <ActiveExercise>[];
    for (final e in exerciseRows) {
      final sets = await _sessionDao.getSets(e.id);
      exercises.add(
        ActiveExercise(
          id: e.id,
          sourceExerciseId: e.sourceExerciseId,
          name: e.name,
          primaryMuscle: e.primaryMuscle,
          secondaryMuscles: e.secondaryMuscles,
          equipment: e.equipment,
          tracking: e.tracking,
          sets: sets
              .map((s) => ActiveSet(
                    id: s.id,
                    setType: s.setType,
                    targetReps: s.targetReps,
                    targetWeight: s.targetWeight,
                    targetSeconds: s.targetSeconds,
                    actualReps: s.actualReps,
                    actualWeight: s.actualWeight,
                    actualSeconds: s.actualSeconds,
                    isCompleted: s.isCompleted,
                    completedAt: s.completedAt,
                  ))
              .toList(),
        ),
      );
    }
    return ActiveSession(
      id: row.id,
      title: row.title,
      templateId: row.templateId,
      startedAt: row.startedAt,
      status: row.status,
      completedAt: row.completedAt,
      exercises: exercises,
    );
  }

  Future<void> persist(ActiveSession s) async {
    final session = WorkoutSessionsCompanion(
      id: Value(s.id),
      title: Value(s.title),
      templateId: Value(s.templateId),
      status: Value(s.status),
      startedAt: Value(s.startedAt),
      completedAt: Value(s.completedAt),
    );

    final exerciseRows = <SessionExercisesCompanion>[];
    final setRows = <SessionSetsCompanion>[];
    for (var i = 0; i < s.exercises.length; i++) {
      final e = s.exercises[i];
      exerciseRows.add(
        SessionExercisesCompanion.insert(
          id: e.id,
          sessionId: s.id,
          name: e.name,
          primaryMuscle: e.primaryMuscle,
          secondaryMuscles: e.secondaryMuscles,
          equipment: e.equipment,
          orderIndex: i,
          sourceExerciseId: Value(e.sourceExerciseId),
          tracking: Value(e.tracking),
        ),
      );
      for (var j = 0; j < e.sets.length; j++) {
        final st = e.sets[j];
        setRows.add(
          SessionSetsCompanion.insert(
            id: st.id,
            sessionExerciseId: e.id,
            orderIndex: j,
            setType: st.setType,
            targetReps: Value(st.targetReps),
            targetWeight: Value(st.targetWeight),
            targetSeconds: Value(st.targetSeconds),
            actualReps: Value(st.actualReps),
            actualWeight: Value(st.actualWeight),
            actualSeconds: Value(st.actualSeconds),
            isCompleted: Value(st.isCompleted),
            completedAt: Value(st.completedAt),
          ),
        );
      }
    }

    await _sessionDao.saveGraph(
      session: session,
      exercises: exerciseRows,
      sets: setRows,
    );
  }

  /// Marks the session completed. [completedAt] overrides the timestamp (used
  /// by stale recovery to pin it to the last completed set).
  Future<void> finish(ActiveSession s, {int? completedAt}) async {
    s.status = SessionStatus.completed;
    s.completedAt = completedAt ?? _now;
    await persist(s);
  }

  Future<void> discard(ActiveSession s) => _sessionDao.deleteSession(s.id);

  /// Overwrites the source template's set targets with this session's actual
  /// values (progressive overload). Best-effort, position-matched per exercise.
  Future<void> syncToPlan(ActiveSession s) async {
    final templateId = s.templateId;
    if (templateId == null) return;
    final templateExercises = await _templateDao.getExercises(templateId);
    final teByExerciseId = {for (final te in templateExercises) te.exerciseId: te};

    for (final ae in s.exercises) {
      final srcId = ae.sourceExerciseId;
      if (srcId == null) continue;
      final te = teByExerciseId[srcId];
      if (te == null) continue;
      final templateSets = await _templateDao.getSets(te.id);
      for (var i = 0; i < templateSets.length && i < ae.sets.length; i++) {
        final aset = ae.sets[i];
        await _templateDao.updateSetTargets(
          templateSets[i].id,
          reps: aset.effectiveReps,
          weight: aset.effectiveWeight,
          seconds: aset.effectiveSeconds,
        );
      }
    }
    await _templateDao.touch(templateId, _now);
  }
}
