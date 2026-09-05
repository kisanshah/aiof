import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';

import '../../../core/router/app_router.dart';
import 'start_workout_sheet.dart';
import 'widgets/app_bottom_nav.dart';

/// Root shell hosting the bottom-nav tabs. The mini-player slot above the nav
/// is reserved for the Phase-3 floating workout player.
@RoutePage()
class MainShellPage extends StatelessWidget {
  const MainShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    return AutoTabsRouter(
      routes: const [
        RoutinesRoute(),
        ExercisesRoute(),
        ProgressRoute(),
      ],
      transitionBuilder: (context, child, animation) =>
          FadeTransition(opacity: animation, child: child),
      builder: (context, child) {
        final tabsRouter = AutoTabsRouter.of(context);
        return Scaffold(
          extendBody: true,
          body: child,
          bottomNavigationBar: AppBottomNav(
            currentIndex: tabsRouter.activeIndex,
            onTap: tabsRouter.setActiveIndex,
            onStart: () => showStartWorkoutSheet(context),
          ),
        );
      },
    );
  }
}
