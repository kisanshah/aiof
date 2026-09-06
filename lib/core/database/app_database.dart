import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../enums/enums.dart';
import 'converters.dart';
import 'daos/analytics_dao.dart';
import 'daos/exercise_dao.dart';
import 'daos/session_dao.dart';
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
  ],
  daos: [ExerciseDao, TemplateDao, SessionDao, AnalyticsDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(driftDatabase(name: 'aiof_workout'));

  /// In-memory executor injection point for tests.
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        beforeOpen: (details) async {
          // Enforce ON DELETE CASCADE relationships.
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}
