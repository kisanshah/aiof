import 'package:aiof/features/workout/presentation/pages/live_workout_page.dart';
import 'package:auto_route/auto_route.dart';
import 'package:injectable/injectable.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/body/presentation/pages/body_page.dart';
import '../../features/diet/presentation/pages/diet_page.dart';
import '../../features/exercises/presentation/pages/custom_exercise_page.dart';
import '../../features/exercises/presentation/pages/exercise_picker_page.dart';
import '../../features/exercises/presentation/pages/exercises_page.dart';
import '../../features/history/presentation/pages/history_detail_page.dart';
import '../../features/history/presentation/pages/history_page.dart';
import '../../features/progress/presentation/pages/progress_page.dart';
import '../../features/routines/presentation/pages/routine_calendar_page.dart';
import '../../features/routines/presentation/pages/routines_page.dart';
import '../../features/routines/presentation/pages/template_editor_page.dart';
import '../../features/settings/presentation/pages/account_auth_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/shell/presentation/main_shell_page.dart';

part 'app_router.gr.dart';

@lazySingleton
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
        AutoRoute(
          page: MainShellRoute.page,
          path: '/',
          initial: true,
          children: [
            AutoRoute(page: RoutinesRoute.page, path: 'routines', initial: true),
            AutoRoute(page: ExercisesRoute.page, path: 'exercises'),
            AutoRoute(page: DietRoute.page, path: 'diet'),
            AutoRoute(page: ProgressRoute.page, path: 'progress'),
            AutoRoute(page: SettingsRoute.page, path: 'account'),
          ],
        ),
        AutoRoute(page: TemplateEditorRoute.page, path: '/template-editor'),
        AutoRoute(page: ExercisePickerRoute.page, path: '/exercise-picker'),
        AutoRoute(page: CustomExerciseRoute.page, path: '/custom-exercise'),
        // Scales + fades up so opening from the mini-player reads as the card
        // expanding into the full session page.
        CustomRoute(
          page: LiveWorkoutRoute.page,
          path: '/live-workout',
          transitionsBuilder: _expandTransition,
          duration: const Duration(milliseconds: 300),
          reverseDuration: const Duration(milliseconds: 240),
        ),
        AutoRoute(page: SettingsRoute.page, path: '/settings'),
        AutoRoute(page: AccountAuthRoute.page, path: '/account-auth'),
        AutoRoute(page: RoutineCalendarRoute.page, path: '/routine-calendar'),
        AutoRoute(page: HistoryRoute.page, path: '/history'),
        AutoRoute(page: HistoryDetailRoute.page, path: '/history/:sessionId'),
        AutoRoute(page: BodyRoute.page, path: '/body'),
      ];
}

/// A fade + scale-up that makes a pushed page feel like it grows into view.
Widget _expandTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  final curved = CurvedAnimation(
    parent: animation,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  return FadeTransition(
    opacity: curved,
    child: ScaleTransition(
      scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
      child: child,
    ),
  );
}
