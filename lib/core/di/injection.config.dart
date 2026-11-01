// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:uuid/uuid.dart' as _i706;

import '../../features/analytics/data/analytics_repository.dart' as _i981;
import '../../features/analytics/presentation/cubit/analytics_cubit.dart'
    as _i821;
import '../../features/body/data/body_repository.dart' as _i109;
import '../../features/body/presentation/cubit/body_cubit.dart' as _i681;
import '../../features/diet/data/diet_repository.dart' as _i835;
import '../../features/diet/data/food_repository.dart' as _i102;
import '../../features/diet/data/meal_log_repository.dart' as _i152;
import '../../features/diet/data/water_repository.dart' as _i898;
import '../../features/diet/presentation/cubit/daily_diet_cubit.dart' as _i153;
import '../../features/diet/presentation/cubit/diet_goal_cubit.dart' as _i674;
import '../../features/diet/presentation/cubit/pantry_cubit.dart' as _i774;
import '../../features/exercises/data/exercise_repository.dart' as _i857;
import '../../features/exercises/presentation/cubit/exercise_catalog_cubit.dart'
    as _i959;
import '../../features/history/data/history_repository.dart' as _i769;
import '../../features/history/presentation/cubit/history_cubit.dart' as _i232;
import '../../features/routines/data/template_repository.dart' as _i623;
import '../../features/routines/presentation/cubit/template_editor_cubit.dart'
    as _i151;
import '../../features/routines/presentation/cubit/template_list_cubit.dart'
    as _i627;
import '../../features/workout/data/workout_repository.dart' as _i33;
import '../../features/workout/presentation/cubit/active_workout_cubit.dart'
    as _i630;
import '../database/app_database.dart' as _i982;
import '../database/daos/analytics_dao.dart' as _i169;
import '../database/daos/body_dao.dart' as _i597;
import '../database/daos/diet_dao.dart' as _i156;
import '../database/daos/exercise_dao.dart' as _i80;
import '../database/daos/food_dao.dart' as _i1042;
import '../database/daos/meal_log_dao.dart' as _i254;
import '../database/daos/meta_dao.dart' as _i163;
import '../database/daos/session_dao.dart' as _i674;
import '../database/daos/settings_dao.dart' as _i279;
import '../database/daos/template_dao.dart' as _i709;
import '../database/daos/water_log_dao.dart' as _i454;
import '../database/seed/database_seeder.dart' as _i363;
import '../database/seed/exercise_catalog_importer.dart' as _i577;
import '../services/notification_service.dart' as _i941;
import '../settings/settings.dart' as _i405;
import '../settings/settings_cubit.dart' as _i723;
import '../settings/settings_repository.dart' as _i803;
import 'register_module.dart' as _i291;

extension GetItInjectableX on _i174.GetIt {
// initializes the registration of main-scope dependencies inside of GetIt
  _i174.GetIt init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) {
    final gh = _i526.GetItHelper(
      this,
      environment,
      environmentFilter,
    );
    final registerModule = _$RegisterModule();
    gh.lazySingleton<_i982.AppDatabase>(() => registerModule.database);
    gh.lazySingleton<_i706.Uuid>(() => registerModule.uuid);
    gh.lazySingleton<_i941.NotificationService>(
        () => _i941.NotificationService());
    gh.lazySingleton<_i80.ExerciseDao>(
        () => registerModule.exerciseDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i709.TemplateDao>(
        () => registerModule.templateDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i674.SessionDao>(
        () => registerModule.sessionDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i169.AnalyticsDao>(
        () => registerModule.analyticsDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i156.DietDao>(
        () => registerModule.dietDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i1042.FoodDao>(
        () => registerModule.foodDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i254.MealLogDao>(
        () => registerModule.mealLogDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i454.WaterLogDao>(
        () => registerModule.waterLogDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i279.SettingsDao>(
        () => registerModule.settingsDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i597.BodyDao>(
        () => registerModule.bodyDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i163.MetaDao>(
        () => _i163.MetaDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i577.ExerciseCatalogImporter>(
        () => _i577.ExerciseCatalogImporter(
              gh<_i80.ExerciseDao>(),
              gh<_i163.MetaDao>(),
            ));
    gh.lazySingleton<_i981.AnalyticsRepository>(
        () => _i981.AnalyticsRepository(gh<_i169.AnalyticsDao>()));
    gh.lazySingleton<_i33.WorkoutRepository>(() => _i33.WorkoutRepository(
          gh<_i674.SessionDao>(),
          gh<_i709.TemplateDao>(),
          gh<_i80.ExerciseDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.lazySingleton<_i152.MealLogRepository>(() => _i152.MealLogRepository(
          gh<_i254.MealLogDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.lazySingleton<_i769.HistoryRepository>(
        () => _i769.HistoryRepository(gh<_i674.SessionDao>()));
    gh.factory<_i821.AnalyticsCubit>(
        () => _i821.AnalyticsCubit(gh<_i981.AnalyticsRepository>()));
    gh.lazySingleton<_i857.ExerciseRepository>(() => _i857.ExerciseRepository(
          gh<_i80.ExerciseDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.lazySingleton<_i835.DietRepository>(() => _i835.DietRepository(
          gh<_i156.DietDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.lazySingleton<_i803.SettingsRepository>(
        () => _i803.SettingsRepository(gh<_i279.SettingsDao>()));
    gh.lazySingleton<_i109.BodyRepository>(() => _i109.BodyRepository(
          gh<_i597.BodyDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.factory<_i674.DietGoalCubit>(
        () => _i674.DietGoalCubit(gh<_i835.DietRepository>()));
    gh.lazySingleton<_i102.FoodRepository>(() => _i102.FoodRepository(
          gh<_i1042.FoodDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.factory<_i774.PantryCubit>(
        () => _i774.PantryCubit(gh<_i102.FoodRepository>()));
    gh.lazySingleton<_i898.WaterRepository>(
        () => _i898.WaterRepository(gh<_i454.WaterLogDao>()));
    gh.lazySingleton<_i363.DatabaseSeeder>(() => _i363.DatabaseSeeder(
          gh<_i80.ExerciseDao>(),
          gh<_i1042.FoodDao>(),
          gh<_i577.ExerciseCatalogImporter>(),
        ));
    gh.lazySingleton<_i623.TemplateRepository>(() => _i623.TemplateRepository(
          gh<_i709.TemplateDao>(),
          gh<_i80.ExerciseDao>(),
          gh<_i706.Uuid>(),
          gh<_i941.NotificationService>(),
        ));
    gh.factory<_i627.TemplateListCubit>(
        () => _i627.TemplateListCubit(gh<_i623.TemplateRepository>()));
    gh.factory<_i151.TemplateEditorCubit>(
        () => _i151.TemplateEditorCubit(gh<_i623.TemplateRepository>()));
    gh.factory<_i232.HistoryCubit>(
        () => _i232.HistoryCubit(gh<_i769.HistoryRepository>()));
    gh.factory<_i681.BodyCubit>(
        () => _i681.BodyCubit(gh<_i109.BodyRepository>()));
    gh.lazySingleton<_i630.ActiveWorkoutCubit>(() => _i630.ActiveWorkoutCubit(
          gh<_i33.WorkoutRepository>(),
          gh<_i706.Uuid>(),
          gh<_i405.SettingsRepository>(),
        ));
    gh.factory<_i959.ExerciseCatalogCubit>(
        () => _i959.ExerciseCatalogCubit(gh<_i857.ExerciseRepository>()));
    gh.lazySingleton<_i723.SettingsCubit>(
        () => _i723.SettingsCubit(gh<_i803.SettingsRepository>()));
    gh.factory<_i153.DailyDietCubit>(() => _i153.DailyDietCubit(
          gh<_i152.MealLogRepository>(),
          gh<_i898.WaterRepository>(),
          gh<_i674.SessionDao>(),
        ));
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
