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
import '../../features/exercises/data/exercise_repository.dart' as _i857;
import '../../features/exercises/presentation/cubit/exercise_catalog_cubit.dart'
    as _i959;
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
import '../database/daos/exercise_dao.dart' as _i80;
import '../database/daos/session_dao.dart' as _i674;
import '../database/daos/template_dao.dart' as _i709;
import '../database/seed/database_seeder.dart' as _i363;
import '../services/notification_service.dart' as _i941;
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
    gh.lazySingleton<_i981.AnalyticsRepository>(
        () => _i981.AnalyticsRepository(gh<_i169.AnalyticsDao>()));
    gh.lazySingleton<_i33.WorkoutRepository>(() => _i33.WorkoutRepository(
          gh<_i674.SessionDao>(),
          gh<_i709.TemplateDao>(),
          gh<_i80.ExerciseDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.factory<_i821.AnalyticsCubit>(
        () => _i821.AnalyticsCubit(gh<_i981.AnalyticsRepository>()));
    gh.lazySingleton<_i857.ExerciseRepository>(() => _i857.ExerciseRepository(
          gh<_i80.ExerciseDao>(),
          gh<_i706.Uuid>(),
        ));
    gh.lazySingleton<_i363.DatabaseSeeder>(
        () => _i363.DatabaseSeeder(gh<_i80.ExerciseDao>()));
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
    gh.lazySingleton<_i630.ActiveWorkoutCubit>(() => _i630.ActiveWorkoutCubit(
          gh<_i33.WorkoutRepository>(),
          gh<_i706.Uuid>(),
        ));
    gh.factory<_i959.ExerciseCatalogCubit>(
        () => _i959.ExerciseCatalogCubit(gh<_i857.ExerciseRepository>()));
    return this;
  }
}

class _$RegisterModule extends _i291.RegisterModule {}
