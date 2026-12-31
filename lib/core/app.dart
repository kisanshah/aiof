import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../features/workout/presentation/cubit/active_workout_cubit.dart';
import 'auth/auth_cubit.dart';
import 'di/injection.dart';
import 'router/app_router.dart';
import 'settings/settings.dart';
import 'sync/sync_cubit.dart';
import 'theme/theme.dart';

/// Root application widget. Wires the auto_route config and the light/dark
/// themes. [SettingsCubit] sits above `MaterialApp` so the persisted theme
/// mode drives the whole tree and `context.units` resolves on every route.
class AiofApp extends StatelessWidget {
  const AiofApp({super.key});

  @override
  Widget build(BuildContext context) {
    final router = getIt<AppRouter>();
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: getIt<SettingsCubit>()),
        // The live-workout engine is shared by the mini-player and the workout
        // screen, so it must outlive any single route.
        BlocProvider.value(value: getIt<ActiveWorkoutCubit>()),
        BlocProvider.value(value: getIt<AuthCubit>()),
        BlocProvider.value(value: getIt<SyncCubit>()),
      ],
      child: BlocBuilder<SettingsCubit, AppSettings>(
        buildWhen: (prev, curr) => prev.themeMode != curr.themeMode,
        builder: (context, settings) {
          return MaterialApp.router(
            title: 'aiof',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: settings.themeMode.material,
            routerConfig: router.config(),
          );
        },
      ),
    );
  }
}
