import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

part 'template_dao.g.dart';

@DriftAccessor(
  tables: [RoutineTemplates, TemplateExercises, TemplateSets, Exercises],
)
class TemplateDao extends DatabaseAccessor<AppDatabase>
    with _$TemplateDaoMixin {
  TemplateDao(super.db);

  Stream<List<RoutineTemplate>> watchTemplates() {
    return (select(routineTemplates)
          ..where((t) => t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
        .watch();
  }

  /// Reactive per-template exercise counts (for list cards), keyed by templateId.
  Stream<Map<String, int>> watchExerciseCounts() {
    final count = templateExercises.id.count();
    final query = selectOnly(templateExercises)
      ..addColumns([templateExercises.templateId, count])
      ..where(templateExercises.deletedAt.isNull())
      ..groupBy([templateExercises.templateId]);
    return query.watch().map((rows) {
      return {
        for (final row in rows)
          row.read(templateExercises.templateId)!: row.read(count) ?? 0,
      };
    });
  }

  Future<RoutineTemplate?> getTemplate(String id) {
    return (select(routineTemplates)
          ..where((t) => t.id.equals(id) & t.deletedAt.isNull()))
        .getSingleOrNull();
  }

  Future<List<TemplateExercise>> getExercises(String templateId) {
    return (select(templateExercises)
          ..where((t) =>
              t.templateId.equals(templateId) & t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  Future<List<TemplateSet>> getSets(String templateExerciseId) {
    return (select(templateSets)
          ..where((t) =>
              t.templateExerciseId.equals(templateExerciseId) &
              t.deletedAt.isNull())
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  /// Full create-or-replace of a template and its exercise/set graph, atomically.
  /// Removed children are soft-deleted and queued in `sync_outbox`.
  Future<void> upsertTemplateGraph({
    required RoutineTemplatesCompanion template,
    required List<TemplateExercisesCompanion> exerciseRows,
    required List<TemplateSetsCompanion> setRows,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final templateTs =
        template.updatedAt.present ? template.updatedAt.value : now;
    final stampedTemplate =
        template.copyWith(updatedAt: Value(templateTs), deletedAt: const Value(null));
    final stampedExercises = [
      for (final e in exerciseRows)
        e.copyWith(
          updatedAt: Value(e.updatedAt.present ? e.updatedAt.value : now),
          deletedAt: const Value(null),
        ),
    ];
    final stampedSets = [
      for (final s in setRows)
        s.copyWith(
          updatedAt: Value(s.updatedAt.present ? s.updatedAt.value : now),
          deletedAt: const Value(null),
        ),
    ];

    await transaction(() async {
      final id = stampedTemplate.id.value;
      final existingExercises = await getExercises(id);
      final existingExIds = [for (final e in existingExercises) e.id];
      final existingSets = existingExIds.isEmpty
          ? const <TemplateSet>[]
          : await (select(templateSets)
                ..where((t) =>
                    t.templateExerciseId.isIn(existingExIds) &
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

      await into(routineTemplates).insertOnConflictUpdate(stampedTemplate);
      if (removedSetIds.isNotEmpty) {
        await (update(templateSets)..where((t) => t.id.isIn(removedSetIds)))
            .write(TemplateSetsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ));
      }
      if (removedExIds.isNotEmpty) {
        await (update(templateExercises)..where((t) => t.id.isIn(removedExIds)))
            .write(TemplateExercisesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ));
      }

      // Parents before children so FK checks pass.
      await batch(
          (b) => b.insertAllOnConflictUpdate(templateExercises, stampedExercises));
      await batch((b) => b.insertAllOnConflictUpdate(templateSets, stampedSets));

      await db.enqueueOutboxBatch([
        SyncOutboxCompanion.insert(
          entityTable: 'routine_templates',
          rowId: id,
          updatedAt: templateTs,
        ),
        for (final e in stampedExercises)
          SyncOutboxCompanion.insert(
            entityTable: 'template_exercises',
            rowId: e.id.value,
            updatedAt: e.updatedAt.value,
          ),
        for (final s in stampedSets)
          SyncOutboxCompanion.insert(
            entityTable: 'template_sets',
            rowId: s.id.value,
            updatedAt: s.updatedAt.value,
          ),
        for (final exId in removedExIds)
          SyncOutboxCompanion.insert(
            entityTable: 'template_exercises',
            rowId: exId,
            updatedAt: now,
          ),
        for (final setId in removedSetIds)
          SyncOutboxCompanion.insert(
            entityTable: 'template_sets',
            rowId: setId,
            updatedAt: now,
          ),
      ]);
    });
  }

  Future<void> deleteTemplate(String id) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      final exRows = await getExercises(id);
      final exIds = [for (final e in exRows) e.id];
      final setRows = exIds.isEmpty
          ? const <TemplateSet>[]
          : await (select(templateSets)
                ..where((t) =>
                    t.templateExerciseId.isIn(exIds) & t.deletedAt.isNull()))
              .get();

      if (setRows.isNotEmpty) {
        await (update(templateSets)
              ..where((t) => t.id.isIn([for (final s in setRows) s.id])))
            .write(TemplateSetsCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ));
      }
      if (exIds.isNotEmpty) {
        await (update(templateExercises)..where((t) => t.id.isIn(exIds)))
            .write(TemplateExercisesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ));
      }
      await (update(routineTemplates)..where((t) => t.id.equals(id))).write(
        RoutineTemplatesCompanion(
          deletedAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      await db.enqueueOutboxBatch([
        SyncOutboxCompanion.insert(
          entityTable: 'routine_templates',
          rowId: id,
          updatedAt: now,
        ),
        for (final exId in exIds)
          SyncOutboxCompanion.insert(
            entityTable: 'template_exercises',
            rowId: exId,
            updatedAt: now,
          ),
        for (final s in setRows)
          SyncOutboxCompanion.insert(
            entityTable: 'template_sets',
            rowId: s.id,
            updatedAt: now,
          ),
      ]);
    });
  }

  /// Overwrites a planned set's targets (used by Sync to Plan).
  Future<void> updateSetTargets(
    String setId, {
    int? reps,
    double? weight,
    int? seconds,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (update(templateSets)..where((t) => t.id.equals(setId))).write(
        TemplateSetsCompanion(
          targetReps: Value(reps),
          targetWeight: Value(weight),
          targetSeconds: Value(seconds),
          updatedAt: Value(now),
        ),
      );
      await db.enqueueOutbox('template_sets', setId, now);
    });
  }

  Future<void> touch(String templateId, int timestamp) {
    return transaction(() async {
      await (update(routineTemplates)..where((t) => t.id.equals(templateId)))
          .write(RoutineTemplatesCompanion(updatedAt: Value(timestamp)));
      await db.enqueueOutbox('routine_templates', templateId, timestamp);
    });
  }

  Future<void> updateSortOrders(Map<String, int> orderById) async {
    await transaction(() async {
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final entry in orderById.entries) {
        await (update(routineTemplates)..where((t) => t.id.equals(entry.key)))
            .write(RoutineTemplatesCompanion(
          sortOrder: Value(entry.value),
          updatedAt: Value(now),
        ));
      }
      await db.enqueueOutboxBatch([
        for (final id in orderById.keys)
          SyncOutboxCompanion.insert(
            entityTable: 'routine_templates',
            rowId: id,
            updatedAt: now,
          ),
      ]);
    });
  }
}
