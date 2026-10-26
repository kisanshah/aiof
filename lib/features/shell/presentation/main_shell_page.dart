import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/router/app_router.dart';
import '../../../core/settings/settings.dart';
import '../../../core/theme/theme.dart';
import '../../workout/domain/active_models.dart';
import '../../workout/presentation/cubit/active_workout_cubit.dart';
import '../../workout/presentation/widgets/workout_mini_player.dart';
import 'start_workout_sheet.dart';
import 'widgets/app_bottom_nav.dart';

/// Root shell hosting the bottom-nav tabs, the floating workout mini-player,
/// and stale-workout recovery on launch.
@RoutePage()
class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key});

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  bool _staleHandled = false;

  @override
  void initState() {
    super.initState();
    // The restore()/stale check runs before the app builds, so handle any
    // pending stale session on the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final stale = context.read<ActiveWorkoutCubit>().state.staleSession;
      if (stale != null) _handleStale(stale);
    });
  }

  void _handleStale(ActiveSession stale) {
    if (_staleHandled) return;
    _staleHandled = true;
    final cubit = context.read<ActiveWorkoutCubit>();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        final c = dialogContext.colors;
        return AlertDialog(
          title: const Text('You left a workout running'),
          content: Text(
            '"${stale.title}" has ${stale.completedSetCount} completed '
            'set${stale.completedSetCount == 1 ? '' : 's'}. '
            'Save your progress or discard it?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                cubit.resolveStaleDiscard();
              },
              child: Text('Discard', style: TextStyle(color: c.danger)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                cubit.resolveStaleSave();
              },
              child: Text('Save', style: TextStyle(color: c.primary)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SettingsCubit, AppSettings>(
      buildWhen: (prev, curr) => prev.dietEnabled != curr.dietEnabled,
      builder: (settingsContext, settings) {
        final routes = _buildRoutes(settings.dietEnabled);
        return AutoTabsRouter(
          routes: routes,
          transitionBuilder: (context, child, animation) =>
              FadeTransition(opacity: animation, child: child),
          builder: (context, child) {
            final tabsRouter = AutoTabsRouter.of(context);
            return BlocConsumer<ActiveWorkoutCubit, ActiveWorkoutState>(
          listenWhen: (prev, curr) =>
              curr.staleSession != null &&
              prev.staleSession?.id != curr.staleSession?.id,
          listener: (context, state) {
            if (state.staleSession != null) _handleStale(state.staleSession!);
          },
          builder: (context, state) {
            return Scaffold(
              extendBody: true,
              body: child,
              bottomNavigationBar: AppBottomNav(
                currentIndex: tabsRouter.activeIndex,
                onTap: tabsRouter.setActiveIndex,
                onStart: () {
                  if (state.hasActive) {
                    context.router.push(const LiveWorkoutRoute());
                  } else {
                    showStartWorkoutSheet(context);
                  }
                },
                miniPlayer: state.hasActive
                    ? WorkoutMiniPlayer(
                        onTap: () =>
                            context.router.push(const LiveWorkoutRoute()),
                      )
                    : null,
                dietEnabled: settings.dietEnabled,
              ),
            );
          },
        );
            },
          );
      },
    );
  }

  List<PageRouteInfo> _buildRoutes(bool dietEnabled) {
    final routes = [
      const RoutinesRoute(),
      const ExercisesRoute(),
      const ProgressRoute(),
    ];
    if (dietEnabled) {
      routes.insert(2, const DietRoute());
    }
    return routes;
  }
}
