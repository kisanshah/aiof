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
  int get schemaVersion => 12;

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
        },
        beforeOpen: (details) async {
          // Enforce ON DELETE CASCADE relationships.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
