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
          ..orderBy([(t) => OrderingTerm(expression: t.sortOrder)]))
        .watch();
  }

  /// Reactive per-template exercise counts (for list cards), keyed by templateId.
  Stream<Map<String, int>> watchExerciseCounts() {
    final count = templateExercises.id.count();
    final query = selectOnly(templateExercises)
      ..addColumns([templateExercises.templateId, count])
      ..groupBy([templateExercises.templateId]);
    return query.watch().map((rows) {
      return {
        for (final row in rows)
          row.read(templateExercises.templateId)!: row.read(count) ?? 0,
      };
    });
  }

  Future<RoutineTemplate?> getTemplate(String id) {
    return (select(routineTemplates)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  Future<List<TemplateExercise>> getExercises(String templateId) {
    return (select(templateExercises)
          ..where((t) => t.templateId.equals(templateId))
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  Future<List<TemplateSet>> getSets(String templateExerciseId) {
    return (select(templateSets)
          ..where((t) => t.templateExerciseId.equals(templateExerciseId))
          ..orderBy([(t) => OrderingTerm(expression: t.orderIndex)]))
        .get();
  }

  /// Full create-or-replace of a template and its exercise/set graph, atomically.
  /// Existing children are cleared (sets cascade from exercises) then re-inserted
  /// from the edited draft — keeping persistence consistent with the in-memory draft.
  Future<void> upsertTemplateGraph({
    required RoutineTemplatesCompanion template,
    required List<TemplateExercisesCompanion> exerciseRows,
    required List<TemplateSetsCompanion> setRows,
  }) async {
    await transaction(() async {
      final id = template.id.value;
      await into(routineTemplates).insertOnConflictUpdate(template);
      await (delete(templateExercises)..where((t) => t.templateId.equals(id)))
          .go();
      // Parents before children so FK checks pass.
      await batch((b) => b.insertAll(templateExercises, exerciseRows));
      await batch((b) => b.insertAll(templateSets, setRows));
    });
  }

  Future<void> deleteTemplate(String id) {
    return (delete(routineTemplates)..where((t) => t.id.equals(id))).go();
  }

  /// Overwrites a planned set's targets (used by Sync to Plan).
  Future<void> updateSetTargets(
    String setId, {
    int? reps,
    double? weight,
    int? seconds,
  }) {
    return (update(templateSets)..where((t) => t.id.equals(setId))).write(
      TemplateSetsCompanion(
        targetReps: Value(reps),
        targetWeight: Value(weight),
        targetSeconds: Value(seconds),
      ),
    );
  }

  Future<void> touch(String templateId, int timestamp) {
    return (update(routineTemplates)..where((t) => t.id.equals(templateId)))
        .write(RoutineTemplatesCompanion(updatedAt: Value(timestamp)));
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
    });
  }
}
