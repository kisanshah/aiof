// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

part of 'app_router.dart';

/// generated route for
/// [AccountAuthPage]
class AccountAuthRoute extends PageRouteInfo<void> {
  const AccountAuthRoute({List<PageRouteInfo>? children})
      : super(AccountAuthRoute.name, initialChildren: children);

  static const String name = 'AccountAuthRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const AccountAuthPage();
    },
  );
}

/// generated route for
/// [BodyPage]
class BodyRoute extends PageRouteInfo<void> {
  const BodyRoute({List<PageRouteInfo>? children})
      : super(BodyRoute.name, initialChildren: children);

  static const String name = 'BodyRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const BodyPage();
    },
  );
}

/// generated route for
/// [CustomExercisePage]
class CustomExerciseRoute extends PageRouteInfo<void> {
  const CustomExerciseRoute({List<PageRouteInfo>? children})
      : super(CustomExerciseRoute.name, initialChildren: children);

  static const String name = 'CustomExerciseRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const CustomExercisePage();
    },
  );
}

/// generated route for
/// [DietPage]
class DietRoute extends PageRouteInfo<void> {
  const DietRoute({List<PageRouteInfo>? children})
      : super(DietRoute.name, initialChildren: children);

  static const String name = 'DietRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const DietPage();
    },
  );
}

/// generated route for
/// [ExercisePickerPage]
class ExercisePickerRoute extends PageRouteInfo<void> {
  const ExercisePickerRoute({List<PageRouteInfo>? children})
      : super(ExercisePickerRoute.name, initialChildren: children);

  static const String name = 'ExercisePickerRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ExercisePickerPage();
    },
  );
}

/// generated route for
/// [ExercisesPage]
class ExercisesRoute extends PageRouteInfo<void> {
  const ExercisesRoute({List<PageRouteInfo>? children})
      : super(ExercisesRoute.name, initialChildren: children);

  static const String name = 'ExercisesRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ExercisesPage();
    },
  );
}

/// generated route for
/// [HistoryDetailPage]
class HistoryDetailRoute extends PageRouteInfo<HistoryDetailRouteArgs> {
  HistoryDetailRoute({
    Key? key,
    required String sessionId,
    List<PageRouteInfo>? children,
  }) : super(
          HistoryDetailRoute.name,
          args: HistoryDetailRouteArgs(key: key, sessionId: sessionId),
          initialChildren: children,
        );

  static const String name = 'HistoryDetailRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<HistoryDetailRouteArgs>();
      return HistoryDetailPage(key: args.key, sessionId: args.sessionId);
    },
  );
}

class HistoryDetailRouteArgs {
  const HistoryDetailRouteArgs({this.key, required this.sessionId});

  final Key? key;

  final String sessionId;

  @override
  String toString() {
    return 'HistoryDetailRouteArgs{key: $key, sessionId: $sessionId}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! HistoryDetailRouteArgs) return false;
    return key == other.key && sessionId == other.sessionId;
  }

  @override
  int get hashCode => key.hashCode ^ sessionId.hashCode;
}

/// generated route for
/// [HistoryPage]
class HistoryRoute extends PageRouteInfo<void> {
  const HistoryRoute({List<PageRouteInfo>? children})
      : super(HistoryRoute.name, initialChildren: children);

  static const String name = 'HistoryRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const HistoryPage();
    },
  );
}

/// generated route for
/// [LiveWorkoutPage]
class LiveWorkoutRoute extends PageRouteInfo<void> {
  const LiveWorkoutRoute({List<PageRouteInfo>? children})
      : super(LiveWorkoutRoute.name, initialChildren: children);

  static const String name = 'LiveWorkoutRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const LiveWorkoutPage();
    },
  );
}

/// generated route for
/// [MainShellPage]
class MainShellRoute extends PageRouteInfo<void> {
  const MainShellRoute({List<PageRouteInfo>? children})
      : super(MainShellRoute.name, initialChildren: children);

  static const String name = 'MainShellRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const MainShellPage();
    },
  );
}

/// generated route for
/// [ProgressPage]
class ProgressRoute extends PageRouteInfo<void> {
  const ProgressRoute({List<PageRouteInfo>? children})
      : super(ProgressRoute.name, initialChildren: children);

  static const String name = 'ProgressRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const ProgressPage();
    },
  );
}

/// generated route for
/// [RoutineCalendarPage]
class RoutineCalendarRoute extends PageRouteInfo<void> {
  const RoutineCalendarRoute({List<PageRouteInfo>? children})
      : super(RoutineCalendarRoute.name, initialChildren: children);

  static const String name = 'RoutineCalendarRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const RoutineCalendarPage();
    },
  );
}

/// generated route for
/// [RoutinesPage]
class RoutinesRoute extends PageRouteInfo<void> {
  const RoutinesRoute({List<PageRouteInfo>? children})
      : super(RoutinesRoute.name, initialChildren: children);

  static const String name = 'RoutinesRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const RoutinesPage();
    },
  );
}

/// generated route for
/// [SettingsPage]
class SettingsRoute extends PageRouteInfo<void> {
  const SettingsRoute({List<PageRouteInfo>? children})
      : super(SettingsRoute.name, initialChildren: children);

  static const String name = 'SettingsRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      return const SettingsPage();
    },
  );
}

/// generated route for
/// [TemplateEditorPage]
class TemplateEditorRoute extends PageRouteInfo<TemplateEditorRouteArgs> {
  TemplateEditorRoute({
    Key? key,
    String? templateId,
    List<PageRouteInfo>? children,
  }) : super(
          TemplateEditorRoute.name,
          args: TemplateEditorRouteArgs(key: key, templateId: templateId),
          initialChildren: children,
        );

  static const String name = 'TemplateEditorRoute';

  static PageInfo page = PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<TemplateEditorRouteArgs>(
        orElse: () => const TemplateEditorRouteArgs(),
      );
      return TemplateEditorPage(key: args.key, templateId: args.templateId);
    },
  );
}

class TemplateEditorRouteArgs {
  const TemplateEditorRouteArgs({this.key, this.templateId});

  final Key? key;

  final String? templateId;

  @override
  String toString() {
    return 'TemplateEditorRouteArgs{key: $key, templateId: $templateId}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TemplateEditorRouteArgs) return false;
    return key == other.key && templateId == other.templateId;
  }

  @override
  int get hashCode => key.hashCode ^ templateId.hashCode;
}
