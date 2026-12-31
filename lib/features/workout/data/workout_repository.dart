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

  Future<List<Exercise>> getExercisesByIds(List<String> ids) =>
      _exerciseDao.getByIds(ids);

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

  /// Rewrites the source routine to match what was actually performed:
  /// targets take this session's values (progressive overload), and the
  /// exercise/set structure follows the session too — so an exercise or set
  /// added mid-workout lands in the plan instead of being silently dropped.
  ///
  /// Only the exercise graph is replaced; the routine's own identity (title,
  /// scheduled days, notes, sort order) is carried through untouched.
  Future<void> syncToPlan(ActiveSession s) async {
    final templateId = s.templateId;
    if (templateId == null) return;
    final template = await _templateDao.getTemplate(templateId);
    if (template == null) return;

    final exerciseRows = <TemplateExercisesCompanion>[];
    final setRows = <TemplateSetsCompanion>[];

    for (final ae in s.exercises) {
      // A substituted-in or quick-added exercise still points at a catalog row;
      // without one there is nothing a planned exercise could reference.
      final srcId = ae.sourceExerciseId;
      if (srcId == null) continue;
      // Sets with nothing logged or planned would become blank rows in the
      // routine, so they don't survive the sync.
      final sets =
          ae.sets.where((set) => set.isLoggable(ae.tracking)).toList();
      if (sets.isEmpty) continue;

      final exerciseRowId = _uuid.v4();
      exerciseRows.add(
        TemplateExercisesCompanion.insert(
          id: exerciseRowId,
          templateId: templateId,
          exerciseId: srcId,
          orderIndex: exerciseRows.length,
          tracking: Value(ae.tracking),
        ),
      );
      for (var i = 0; i < sets.length; i++) {
        setRows.add(
          TemplateSetsCompanion.insert(
            id: _uuid.v4(),
            templateExerciseId: exerciseRowId,
            orderIndex: i,
            setType: sets[i].setType,
            targetReps: Value(sets[i].effectiveReps),
            targetWeight: Value(sets[i].effectiveWeight),
            targetSeconds: Value(sets[i].effectiveSeconds),
          ),
        );
      }
    }

    // Nothing was logged — leave the plan alone rather than emptying it.
    if (exerciseRows.isEmpty) return;

    await _templateDao.upsertTemplateGraph(
      template: RoutineTemplatesCompanion(
        id: Value(template.id),
        title: Value(template.title),
        suggestedDays: Value(template.suggestedDays),
        notes: Value(template.notes),
        sortOrder: Value(template.sortOrder),
        createdAt: Value(template.createdAt),
        updatedAt: Value(_now),
      ),
      exerciseRows: exerciseRows,
      setRows: setRows,
    );
  }
}
