import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/exercise_dao.dart';
import '../../../core/database/daos/template_dao.dart';
import '../../../core/services/notification_service.dart';
import '../domain/template_models.dart';

/// Bridges the routine builder's in-memory [TemplateDraft] and the persisted
/// Drift graph, and keeps suggested-day reminders in sync on save/delete.
@lazySingleton
class TemplateRepository {
  TemplateRepository(
    this._dao,
    this._exerciseDao,
    this._uuid,
    this._notifications,
  );

  final TemplateDao _dao;
  final ExerciseDao _exerciseDao;
  final Uuid _uuid;
  final NotificationService _notifications;

  Stream<List<RoutineTemplate>> watchTemplates() => _dao.watchTemplates();

  Stream<Map<String, int>> watchExerciseCounts() => _dao.watchExerciseCounts();

  Future<List<Exercise>> getExercisesByIds(List<String> ids) =>
      _exerciseDao.getByIds(ids);

  TemplateDraft newDraft() => TemplateDraft(
        id: _uuid.v4(),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      );

  /// Reconstructs a full editable draft (template + ordered exercises + sets).
  Future<TemplateDraft> loadDraft(String templateId) async {
    final template = await _dao.getTemplate(templateId);
    if (template == null) return newDraft();

    final templateExercises = await _dao.getExercises(templateId);
    final exerciseRows =
        await _exerciseDao.getByIds(templateExercises.map((e) => e.exerciseId).toList());
    final exerciseById = {for (final e in exerciseRows) e.id: e};

    final drafts = <TemplateExerciseDraft>[];
    for (final te in templateExercises) {
      final master = exerciseById[te.exerciseId];
      if (master == null) continue; // master exercise removed — skip gracefully.
      final sets = await _dao.getSets(te.id);
      drafts.add(
        TemplateExerciseDraft(
          id: te.id,
          exercise: master,
          // Tracking follows the catalog exercise (auto, not per-routine).
          tracking: master.tracking,
          notes: te.notes,
          sets: sets
              .map((s) => TemplateSetDraft(
                    id: s.id,
                    setType: s.setType,
                    targetReps: s.targetReps,
                    targetWeight: s.targetWeight,
                    targetSeconds: s.targetSeconds,
                  ))
              .toList(),
        ),
      );
    }

    return TemplateDraft(
      id: template.id,
      title: template.title,
      suggestedDays: template.suggestedDays.toSet(),
      notes: template.notes,
      exercises: drafts,
      isNew: false,
      sortOrder: template.sortOrder,
      createdAt: template.createdAt,
    );
  }

  Future<void> saveDraft(TemplateDraft draft) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final template = RoutineTemplatesCompanion(
      id: Value(draft.id),
      title: Value(draft.title.trim()),
      suggestedDays: Value(draft.suggestedDays.toList()..sort()),
      notes: Value(draft.notes),
      sortOrder: Value(draft.sortOrder),
      createdAt: Value(draft.createdAt ?? now),
      updatedAt: Value(now),
    );

    final exerciseRows = <TemplateExercisesCompanion>[];
    final setRows = <TemplateSetsCompanion>[];
    for (var i = 0; i < draft.exercises.length; i++) {
      final ex = draft.exercises[i];
      exerciseRows.add(
        TemplateExercisesCompanion.insert(
          id: ex.id,
          templateId: draft.id,
          exerciseId: ex.exercise.id,
          orderIndex: i,
          notes: Value(ex.notes),
          tracking: Value(ex.tracking),
        ),
      );
      for (var j = 0; j < ex.sets.length; j++) {
        final s = ex.sets[j];
        setRows.add(
          TemplateSetsCompanion.insert(
            id: s.id,
            templateExerciseId: ex.id,
            orderIndex: j,
            setType: s.setType,
            targetReps: Value(s.targetReps),
            targetWeight: Value(s.targetWeight),
            targetSeconds: Value(s.targetSeconds),
          ),
        );
      }
    }

    await _dao.upsertTemplateGraph(
      template: template,
      exerciseRows: exerciseRows,
      setRows: setRows,
    );

    if (draft.suggestedDays.isEmpty) {
      await _notifications.cancelReminders(draft.id);
    } else {
      await _notifications.scheduleWeeklyReminders(
        templateId: draft.id,
        title: draft.title.trim(),
        weekdays: draft.suggestedDays,
      );
    }
  }

  Future<void> deleteTemplate(String id) async {
    await _dao.deleteTemplate(id);
    await _notifications.cancelReminders(id);
  }

  Future<void> duplicateTemplate(String id) async {
    final source = await loadDraft(id);
    final copy = TemplateDraft(
      id: _uuid.v4(),
      title: '${source.title} (Copy)',
      notes: source.notes,
      // Reminders are intentionally not copied.
      exercises: source.exercises
          .map((e) => TemplateExerciseDraft(
                id: _uuid.v4(),
                exercise: e.exercise,
                tracking: e.tracking,
                notes: e.notes,
                sets: e.sets
                    .map((s) => TemplateSetDraft(
                          id: _uuid.v4(),
                          setType: s.setType,
                          targetReps: s.targetReps,
                          targetWeight: s.targetWeight,
                          targetSeconds: s.targetSeconds,
                        ))
                    .toList(),
              ))
          .toList(),
      isNew: true,
      sortOrder: source.sortOrder,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    await saveDraft(copy);
  }

  String newId() => _uuid.v4();
}
