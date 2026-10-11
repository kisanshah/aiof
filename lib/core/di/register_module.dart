import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../database/app_database.dart';
import '../database/daos/analytics_dao.dart';
import '../database/daos/body_dao.dart';
import '../database/daos/diet_dao.dart';
import '../database/daos/exercise_dao.dart';
import '../database/daos/food_dao.dart';
import '../database/daos/meal_log_dao.dart';
import '../database/daos/session_dao.dart';
import '../database/daos/settings_dao.dart';
import '../database/daos/template_dao.dart';
import '../database/daos/water_log_dao.dart';

/// Provides third-party / composed instances that can't be annotated directly.
@module
abstract class RegisterModule {
  @lazySingleton
  AppDatabase get database => AppDatabase();

  @lazySingleton
  ExerciseDao exerciseDao(AppDatabase db) => db.exerciseDao;

  @lazySingleton
  TemplateDao templateDao(AppDatabase db) => db.templateDao;

  @lazySingleton
  SessionDao sessionDao(AppDatabase db) => db.sessionDao;

  @lazySingleton
  AnalyticsDao analyticsDao(AppDatabase db) => db.analyticsDao;

  @lazySingleton
  DietDao dietDao(AppDatabase db) => db.dietDao;

  @lazySingleton
  FoodDao foodDao(AppDatabase db) => db.foodDao;

  @lazySingleton
  MealLogDao mealLogDao(AppDatabase db) => db.mealLogDao;

  @lazySingleton
  WaterLogDao waterLogDao(AppDatabase db) => db.waterLogDao;

  @lazySingleton
  SettingsDao settingsDao(AppDatabase db) => db.settingsDao;

  @lazySingleton
  BodyDao bodyDao(AppDatabase db) => db.bodyDao;

  @lazySingleton
  Uuid get uuid => const Uuid();
}
