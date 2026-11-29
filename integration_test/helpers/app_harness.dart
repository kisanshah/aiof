import 'package:aiof/core/app.dart';
import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/database/seed/database_seeder.dart';
import 'package:aiof/core/di/injection.dart';
import 'package:aiof/core/services/notification_service.dart';
import 'package:aiof/core/settings/settings.dart';
import 'package:aiof/features/workout/presentation/cubit/active_workout_cubit.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stubs the platform notification channels so a test run never touches the
/// real plugin (which has no implementation under the test binding).
class FakeNotificationService extends NotificationService {
  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleWeeklyReminders({
    required String templateId,
    required String title,
    required Set<int> weekdays,
    int hour = 8,
    int minute = 0,
  }) async {}

  @override
  Future<void> cancelReminders(String templateId) async {}
}

/// Boots the real app against a throwaway in-memory database.
///
/// Every test gets a clean DI container: `AppDatabase` is swapped for an
/// in-memory executor *before* anything resolves it, so the DAO registrations
/// (which take the database as a dependency) pick up the test instance.
Future<AppDatabase> bootApp(WidgetTester tester, {bool seed = true}) async {
  await getIt.reset();
  configureDependencies();

  await getIt.unregister<AppDatabase>();
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  getIt.registerLazySingleton<AppDatabase>(() => db);

  await getIt.unregister<NotificationService>();
  getIt.registerLazySingleton<NotificationService>(FakeNotificationService.new);

  if (seed) await getIt<DatabaseSeeder>().ensureSeeded();
  await getIt<SettingsCubit>().load();
  await getIt<ActiveWorkoutCubit>().restore();

  await tester.pumpWidget(const AiofApp());
  await tester.pumpAndSettle();
  return db;
}

/// Tears the container down between tests so singletons never leak state.
Future<void> disposeApp() => getIt.reset();

/// Bottom-nav tab labels, in the order the shell declares them.
abstract final class Tabs {
  static const String routines = 'Routines';
  static const String exercises = 'Exercises';
  static const String diet = 'Diet';
  static const String progress = 'Progress';
}

extension AppHarness on WidgetTester {
  /// Switches to a bottom-nav tab by its label.
  Future<void> openTab(String label) async {
    await tap(find.text(label));
    await pumpAndSettle();
  }

  /// Taps the center Start button in the bottom nav.
  Future<void> tapStartWorkout() async {
    await tap(find.byIcon(Icons.play_arrow_rounded).hitTestable().first);
    await pumpAndSettle();
  }

  /// Taps the first widget matching [finder], scrolling it into view first.
  Future<void> tapOn(Finder finder) async {
    await ensureVisible(finder.first);
    await pumpAndSettle();
    await tap(finder.first);
    await pumpAndSettle();
  }

  /// Taps a visible text label.
  Future<void> tapText(String label) => tapOn(find.text(label));

  /// Types [text] into the nth text field on screen.
  Future<void> enterTextAt(int index, String text) async {
    final field = find.byType(TextField).at(index);
    await ensureVisible(field);
    await tap(field);
    await pumpAndSettle();
    await enterText(field, text);
    await pumpAndSettle();
  }

  /// Advances time without waiting for the tree to go quiet. Required anywhere
  /// a live timer is running — `pumpAndSettle` would spin forever because the
  /// workout clock schedules a frame every second.
  Future<void> pumpFor(Duration duration) async {
    final end = binding.clock.now().add(duration);
    while (binding.clock.now().isBefore(end)) {
      await pump(const Duration(milliseconds: 100));
    }
  }

  /// Dismisses an open modal bottom sheet by tapping the scrim.
  Future<void> dismissSheet() async {
    await tapOn(find.byType(ModalBarrier).last);
  }
}
