import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../enums/enums.dart';
import 'converters.dart';
import 'daos/analytics_dao.dart';
import 'daos/body_dao.dart';
import 'daos/diet_dao.dart';
import 'daos/exercise_dao.dart';
import 'daos/food_dao.dart';
import 'daos/meal_log_dao.dart';
import 'daos/session_dao.dart';
import 'daos/settings_dao.dart';
import 'daos/template_dao.dart';
import 'daos/water_log_dao.dart';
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
    DietGoals,
    Foods,
    DailyMealLogs,
    DailyWaterLogs,
    UserSettings,
    BodyMeasurements,
  ],
  daos: [
    ExerciseDao,
    TemplateDao,
    SessionDao,
    AnalyticsDao,
    DietDao,
    FoodDao,
    MealLogDao,
    WaterLogDao,
    SettingsDao,
    BodyDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'aiof_workout'));

  /// In-memory executor injection point for tests.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(dietGoals);
          }
          if (from < 3) {
            await m.createTable(foods);
          }
          if (from < 4) {
            await m.createTable(dailyMealLogs);
          }
          if (from < 5) {
            await m.createTable(dailyWaterLogs);
          }
          if (from < 6) {
            await m.createTable(userSettings);
            await m.createTable(bodyMeasurements);
          }
        },
        beforeOpen: (details) async {
          // Enforce ON DELETE CASCADE relationships.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
