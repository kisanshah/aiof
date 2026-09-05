import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/workout/presentation/cubit/active_workout_cubit.dart';
import 'di/injection.dart';
import 'router/app_router.dart';
import 'theme/theme.dart';

/// Root application widget. Wires the auto_route config and the light/dark
/// themes (follows the system brightness for full parity).
class AiofApp extends StatefulWidget {
  const AiofApp({super.key});

  @override
  State<AiofApp> createState() => _AiofAppState();
}

class _AiofAppState extends State<AiofApp> {
  final AppRouter _router = AppRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'aiof',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: _router.config(),
      // The live-workout engine sits above the router so the mini-player and
      // workout screen share one instance across every route.
      builder: (context, child) => BlocProvider.value(
        value: getIt<ActiveWorkoutCubit>(),
        child: child!,
      ),
    );
  }
}
