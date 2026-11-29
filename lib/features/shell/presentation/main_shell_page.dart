import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/theme.dart';
import '../../workout/domain/active_models.dart';
import '../../workout/presentation/cubit/active_workout_cubit.dart';
import '../../workout/presentation/widgets/workout_mini_player.dart';
import 'widgets/app_bottom_nav.dart';
import 'widgets/app_side_nav.dart';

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
    return AutoTabsRouter(
      routes: _buildRoutes(),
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
            final miniPlayer = state.hasActive
                ? WorkoutMiniPlayer(
                    onTap: () =>
                        context.router.push(const LiveWorkoutRoute()),
                  )
                : null;

            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 768;
                if (isWide) {
                  return Scaffold(
                    body: Row(
                      children: [
                        AppSideNav(
                          currentIndex: tabsRouter.activeIndex,
                          onTap: tabsRouter.setActiveIndex,
                          miniPlayer: miniPlayer,
                        ),
                        Expanded(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxWidth: 960),
                              child: child,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Scaffold(
                  // The nav bar (and the mini-player above it) is fully opaque, so
                  // there is nothing to show through it — extending the body under
                  // it only hid tab content and swallowed their floating buttons.
                  extendBody: false,
                  body: child,
                  bottomNavigationBar: AppBottomNav(
                    currentIndex: tabsRouter.activeIndex,
                    onTap: tabsRouter.setActiveIndex,
                    miniPlayer: miniPlayer,
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  List<PageRouteInfo> _buildRoutes() {
    return [
      const RoutinesRoute(),
      const ExercisesRoute(),
      const DietRoute(),
      const ProgressRoute(),
      const SettingsRoute(),
    ];
  }
}
