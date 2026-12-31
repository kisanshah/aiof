import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../enums/enums.dart';
import 'converters.dart';
import 'daos/analytics_dao.dart';
import 'daos/body_dao.dart';
import 'daos/meta_dao.dart';
import 'daos/diet_dao.dart';
import 'daos/food_dao.dart';
import 'daos/meal_log_dao.dart';
import 'daos/exercise_dao.dart';
import 'daos/session_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/template_dao.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Exercises,
    RoutineTemplates,
    TemplateExercises,
    TemplateSets,
    WorkoutSessions,
    SessionExercises,
    SessionSets,
    UserSettings,
    BodyMeasurements,
    AppMeta,
    Foods,
    DietGoals,
    MealLogs,
    SyncOutbox,
  ],
  daos: [
    ExerciseDao,
    TemplateDao,
    SessionDao,
    AnalyticsDao,
    SettingsDao,
    BodyDao,
    MetaDao,
    FoodDao,
    DietDao,
    MealLogDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase()
      : super(
          driftDatabase(
            name: 'aiof_workout',
            web: DriftWebOptions(
              sqlite3Wasm: Uri.parse('sqlite3.wasm'),
              driftWorker: Uri.parse('drift_worker.js'),
            ),
          ),
        );

  /// In-memory executor injection point for tests.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 13;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          // Steps 2–5 created the diet module's tables. The module was removed
          // in v10, so there is nothing to create and then drop again.
          if (from < 6) {
            await m.createTable(userSettings);
            await m.createTable(bodyMeasurements);
          }
          if (from < 7) {
            // Per-exercise tracking mode + timed-set duration targets.
            await m.addColumn(templateExercises, templateExercises.tracking);
            await m.addColumn(sessionExercises, sessionExercises.tracking);
            await m.addColumn(templateSets, templateSets.targetSeconds);
            await m.addColumn(sessionSets, sessionSets.targetSeconds);
            await m.addColumn(sessionSets, sessionSets.actualSeconds);
          }
          if (from < 8) {
            // Catalog-level tracking mode. Guarded because an earlier dev build
            // of v7 may or may not have already added this column.
            try {
              await m.addColumn(exercises, exercises.tracking);
            } catch (_) {
              // Column already present — nothing to do.
            }
            // Backfill sensible modes for rows seeded before the column existed,
            // mirroring the seeder (bodyweight → reps-only, Plank → timed).
            await customStatement(
              "UPDATE exercises SET tracking = 'repsOnly' "
              "WHERE equipment = 'bodyweight' AND tracking = 'weightReps'",
            );
            await customStatement(
              "UPDATE exercises SET tracking = 'timed' WHERE name = 'Plank'",
            );
          }
          if (from < 9) {
            // Tracks the imported exercise catalog's version.
            await m.createTable(appMeta);
          }
          if (from < 10) {
            // The diet module was removed before it ever shipped as a reachable
            // feature, so its tables hold nothing worth migrating.
            for (final table in const [
              'diet_goals',
              'foods',
              'daily_meal_logs',
              'daily_water_logs',
            ]) {
              await customStatement('DROP TABLE IF EXISTS $table');
            }
            try {
              await customStatement(
                  'ALTER TABLE user_settings DROP COLUMN diet_enabled');
            } catch (_) {
              // Older SQLite has no DROP COLUMN; the stale column is harmless.
            }
          }
          if (from < 11) {
            // Diet module, rebuilt from scratch.
            await m.createTable(foods);
            await m.createTable(dietGoals);
            await m.createTable(mealLogs);
          }
          if (from < 12) {
            // Named portions (a scoop, a tsp, a glass) on top of g/ml.
            await m.addColumn(foods, foods.portionLabel);
            await m.addColumn(foods, foods.portionGrams);
          }
          if (from < 13) {
            // Cloud sync support: updatedAt, deletedAt (soft delete), and SyncOutbox.
            await m.addColumn(exercises, exercises.updatedAt);
            await m.addColumn(exercises, exercises.deletedAt);
            await m.addColumn(routineTemplates, routineTemplates.deletedAt);
            await m.addColumn(templateExercises, templateExercises.updatedAt);
            await m.addColumn(templateExercises, templateExercises.deletedAt);
            await m.addColumn(templateSets, templateSets.updatedAt);
            await m.addColumn(templateSets, templateSets.deletedAt);
            await m.addColumn(workoutSessions, workoutSessions.updatedAt);
            await m.addColumn(workoutSessions, workoutSessions.deletedAt);
            await m.addColumn(sessionExercises, sessionExercises.updatedAt);
            await m.addColumn(sessionExercises, sessionExercises.deletedAt);
            await m.addColumn(sessionSets, sessionSets.updatedAt);
            await m.addColumn(sessionSets, sessionSets.deletedAt);
            await m.addColumn(bodyMeasurements, bodyMeasurements.updatedAt);
            await m.addColumn(bodyMeasurements, bodyMeasurements.deletedAt);
            await m.addColumn(foods, foods.updatedAt);
            await m.addColumn(foods, foods.deletedAt);
            await m.addColumn(dietGoals, dietGoals.deletedAt);
            await m.addColumn(mealLogs, mealLogs.updatedAt);
            await m.addColumn(mealLogs, mealLogs.deletedAt);

            // Backfill updated_at for existing rows.
            await customStatement(
                'UPDATE exercises SET updated_at = created_at WHERE updated_at = 0');
            await customStatement(
                'UPDATE workout_sessions SET updated_at = COALESCE(completed_at, started_at) WHERE updated_at = 0');
            await customStatement(
                'UPDATE body_measurements SET updated_at = measured_at WHERE updated_at = 0');
            await customStatement(
                'UPDATE foods SET updated_at = created_at WHERE updated_at = 0');
            await customStatement(
                'UPDATE meal_logs SET updated_at = created_at WHERE updated_at = 0');
            await customStatement(
                "UPDATE template_exercises SET updated_at = (strftime('%s','now') * 1000) WHERE updated_at = 0");
            await customStatement(
                "UPDATE template_sets SET updated_at = (strftime('%s','now') * 1000) WHERE updated_at = 0");
            await customStatement(
                "UPDATE session_exercises SET updated_at = (strftime('%s','now') * 1000) WHERE updated_at = 0");
            await customStatement(
                "UPDATE session_sets SET updated_at = COALESCE(completed_at, strftime('%s','now') * 1000) WHERE updated_at = 0");

            await m.createTable(syncOutbox);

            // Queue existing user-owned data for initial cloud push.
            await customStatement(
                "INSERT OR IGNORE INTO sync_outbox (entity_table, row_id, updated_at) "
                "SELECT 'exercises', id, updated_at FROM exercises WHERE is_custom = 1");
            await customStatement(
                "INSERT OR IGNORE INTO sync_outbox (entity_table, row_id, updated_at) "
                "SELECT 'foods', id, updated_at FROM foods WHERE is_custom = 1");
            for (final tbl in const [
              'routine_templates',
              'template_exercises',
              'template_sets',
              'workout_sessions',
              'session_exercises',
              'session_sets',
              'body_measurements',
              'diet_goals',
              'meal_logs',
            ]) {
              await customStatement(
                  "INSERT OR IGNORE INTO sync_outbox (entity_table, row_id, updated_at) "
                  "SELECT '$tbl', id, updated_at FROM $tbl");
            }
            await customStatement(
                "INSERT OR IGNORE INTO sync_outbox (entity_table, row_id, updated_at) "
                "SELECT 'user_settings', 'singleton', updated_at FROM user_settings");
          }
        },
        beforeOpen: (details) async {
          // Enforce ON DELETE CASCADE relationships.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  /// Records a locally mutated row in `sync_outbox` for the next cloud push.
  Future<void> enqueueOutbox(String entityTable, String rowId, int updatedAt) {
    return into(syncOutbox).insertOnConflictUpdate(
      SyncOutboxCompanion.insert(
        entityTable: entityTable,
        rowId: rowId,
        updatedAt: updatedAt,
      ),
    );
  }

  /// Batch-records locally mutated rows in `sync_outbox`.
  Future<void> enqueueOutboxBatch(List<SyncOutboxCompanion> entries) {
    if (entries.isEmpty) return Future.value();
    return batch((b) => b.insertAllOnConflictUpdate(syncOutbox, entries));
  }
}
