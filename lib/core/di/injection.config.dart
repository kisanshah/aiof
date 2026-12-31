// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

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
import '../../features/diet/data/diet_goal_repository.dart' as _i82;
import '../../features/diet/data/food_repository.dart' as _i102;
import '../../features/diet/data/meal_log_repository.dart' as _i152;
import '../../features/diet/presentation/cubit/daily_diet_cubit.dart' as _i153;
import '../../features/diet/presentation/cubit/diet_goal_cubit.dart' as _i675;
import '../../features/diet/presentation/cubit/food_search_cubit.dart' as _i525;
import '../../features/exercises/data/exercise_repository.dart' as _i857;
import '../../features/exercises/presentation/cubit/exercise_catalog_cubit.dart'
    as _i959;
import '../../features/exercises/presentation/cubit/exercise_history_cubit.dart'
    as _i840;
import '../../features/history/data/history_repository.dart' as _i769;
import '../../features/history/presentation/cubit/history_cubit.dart' as _i232;
import '../../features/history/presentation/cubit/history_detail_cubit.dart'
    as _i460;
import '../../features/routines/data/template_repository.dart' as _i623;
import '../../features/routines/presentation/cubit/routine_calendar_cubit.dart'
    as _i867;
import '../../features/routines/presentation/cubit/template_editor_cubit.dart'
    as _i151;
import '../../features/routines/presentation/cubit/template_list_cubit.dart'
    as _i627;
import '../../features/workout/data/workout_repository.dart' as _i33;
import '../../features/workout/presentation/cubit/active_workout_cubit.dart'
    as _i630;
import '../auth/auth_cubit.dart' as _i761;
import '../auth/auth_service.dart' as _i88;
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
import '../database/seed/database_seeder.dart' as _i363;
import '../database/seed/exercise_catalog_importer.dart' as _i577;
import '../database/seed/food_catalog_importer.dart' as _i223;
import '../router/app_router.dart' as _i81;
import '../services/haptic_service.dart' as _i302;
import '../services/notification_service.dart' as _i941;
import '../settings/settings.dart' as _i405;
import '../settings/settings_cubit.dart' as _i723;
import '../settings/settings_repository.dart' as _i803;
import '../sync/sync_cubit.dart' as _i233;
import '../sync/sync_service.dart' as _i520;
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
    gh.lazySingleton<_i88.AuthService>(() => _i88.AuthService());
    gh.lazySingleton<_i982.AppDatabase>(() => registerModule.database);
    gh.lazySingleton<_i706.Uuid>(() => registerModule.uuid);
    gh.lazySingleton<_i81.AppRouter>(() => _i81.AppRouter());
    gh.lazySingleton<_i302.HapticService>(() => _i302.HapticService());
    gh.lazySingleton<_i941.NotificationService>(
        () => _i941.NotificationService());
    gh.lazySingleton<_i761.AuthCubit>(
        () => _i761.AuthCubit(gh<_i88.AuthService>()));
    gh.lazySingleton<_i156.DietDao>(
        () => _i156.DietDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i1042.FoodDao>(
        () => _i1042.FoodDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i254.MealLogDao>(
        () => _i254.MealLogDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i163.MetaDao>(
        () => _i163.MetaDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i80.ExerciseDao>(
        () => registerModule.exerciseDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i709.TemplateDao>(
        () => registerModule.templateDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i674.SessionDao>(
        () => registerModule.sessionDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i169.AnalyticsDao>(
        () => registerModule.analyticsDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i279.SettingsDao>(
        () => registerModule.settingsDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i597.BodyDao>(
        () => registerModule.bodyDao(gh<_i982.AppDatabase>()));
    gh.lazySingleton<_i152.MealLogRepository>(() => _i152.MealLogRepository(
          gh<_i254.MealLogDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.lazySingleton<_i623.TemplateRepository>(() => _i623.TemplateRepository(
          gh<_i709.TemplateDao>(),
          gh<_i80.ExerciseDao>(),
          gh<_i706.Uuid>(),
          gh<_i941.NotificationService>(),
        ));
    gh.lazySingleton<_i981.AnalyticsRepository>(
        () => _i981.AnalyticsRepository(gh<_i169.AnalyticsDao>()));
    gh.lazySingleton<_i82.DietGoalRepository>(() => _i82.DietGoalRepository(
          gh<_i156.DietDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.lazySingleton<_i769.HistoryRepository>(
        () => _i769.HistoryRepository(gh<_i674.SessionDao>()));
    gh.lazySingleton<_i33.WorkoutRepository>(() => _i33.WorkoutRepository(
          gh<_i674.SessionDao>(),
          gh<_i709.TemplateDao>(),
          gh<_i80.ExerciseDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.factory<_i153.DailyDietCubit>(
        () => _i153.DailyDietCubit(gh<_i152.MealLogRepository>()));
    gh.lazySingleton<_i223.FoodCatalogImporter>(() => _i223.FoodCatalogImporter(
          gh<_i1042.FoodDao>(),
          gh<_i163.MetaDao>(),
        ));
    gh.factory<_i821.AnalyticsCubit>(
        () => _i821.AnalyticsCubit(gh<_i981.AnalyticsRepository>()));
    gh.lazySingleton<_i803.SettingsRepository>(
        () => _i803.SettingsRepository(gh<_i279.SettingsDao>()));
    gh.lazySingleton<_i520.SyncService>(() => _i520.SyncService(
          gh<_i982.AppDatabase>(),
          gh<_i88.AuthService>(),
          gh<_i163.MetaDao>(),
        ));
    gh.factory<_i232.HistoryCubit>(
        () => _i232.HistoryCubit(gh<_i769.HistoryRepository>()));
    gh.factory<_i460.HistoryDetailCubit>(
        () => _i460.HistoryDetailCubit(gh<_i769.HistoryRepository>()));
    gh.factory<_i867.RoutineCalendarCubit>(
        () => _i867.RoutineCalendarCubit(gh<_i769.HistoryRepository>()));
    gh.lazySingleton<_i857.ExerciseRepository>(() => _i857.ExerciseRepository(
          gh<_i80.ExerciseDao>(),
          gh<_i674.SessionDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.lazySingleton<_i723.SettingsCubit>(
        () => _i723.SettingsCubit(gh<_i803.SettingsRepository>()));
    gh.lazySingleton<_i109.BodyRepository>(() => _i109.BodyRepository(
          gh<_i597.BodyDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.factory<_i675.DietGoalCubit>(() => _i675.DietGoalCubit(
          gh<_i82.DietGoalRepository>(),
          gh<_i109.BodyRepository>(),
        ));
    gh.factory<_i959.ExerciseCatalogCubit>(
        () => _i959.ExerciseCatalogCubit(gh<_i857.ExerciseRepository>()));
    gh.factory<_i840.ExerciseHistoryCubit>(
        () => _i840.ExerciseHistoryCubit(gh<_i857.ExerciseRepository>()));
    gh.factory<_i151.TemplateEditorCubit>(
        () => _i151.TemplateEditorCubit(gh<_i623.TemplateRepository>()));
    gh.factory<_i627.TemplateListCubit>(
        () => _i627.TemplateListCubit(gh<_i623.TemplateRepository>()));
    gh.lazySingleton<_i577.ExerciseCatalogImporter>(
        () => _i577.ExerciseCatalogImporter(
              gh<_i80.ExerciseDao>(),
              gh<_i163.MetaDao>(),
            ));
    gh.lazySingleton<_i102.FoodRepository>(() => _i102.FoodRepository(
          gh<_i1042.FoodDao>(),
          gh<_i254.MealLogDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.factory<_i681.BodyCubit>(
        () => _i681.BodyCubit(gh<_i109.BodyRepository>()));
    gh.lazySingleton<_i630.ActiveWorkoutCubit>(() => _i630.ActiveWorkoutCubit(
          gh<_i33.WorkoutRepository>(),
          gh<_i706.Uuid>(),
          gh<_i405.SettingsRepository>(),
          gh<_i302.HapticService>(),
        ));
    gh.factory<_i525.FoodSearchCubit>(
        () => _i525.FoodSearchCubit(gh<_i102.FoodRepository>()));
    gh.lazySingleton<_i233.SyncCubit>(
        () => _i233.SyncCubit(gh<_i520.SyncService>()));
    gh.lazySingleton<_i363.DatabaseSeeder>(() => _i363.DatabaseSeeder(
          gh<_i80.ExerciseDao>(),
          gh<_i577.ExerciseCatalogImporter>(),
          gh<_i223.FoodCatalogImporter>(),
        ));
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
