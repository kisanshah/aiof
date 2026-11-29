import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/database/seed/database_seeder.dart';
import 'package:aiof/core/database/seed/exercise_catalog_importer.dart';
import 'package:aiof/core/database/seed/food_catalog_importer.dart';
import 'package:aiof/core/services/notification_service.dart';
import 'package:aiof/core/settings/settings.dart';
import 'package:aiof/core/theme/theme.dart';
import 'package:drift/native.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lazily-created database backing the harness's settings, shared across widget
/// tests so each `testHarness` call doesn't open another sqlite connection.
AppDatabase? _harnessDb;

/// Wraps a widget under test in the app theme + a Scaffold so `context.colors`
/// and the design system resolve correctly, plus a [SettingsCubit] — widgets
/// that read unit preferences (the live set row, for one) look it up by type
/// and throw without a provider in the tree.
Widget testHarness(Widget child) => BlocProvider<SettingsCubit>(
      create: (_) => SettingsCubit(testSettings(_harnessDb ??= newTestDb())),
      child: MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(body: child),
      ),
    );

/// A fresh in-memory database for each test (no disk, no migrations to manage).
AppDatabase newTestDb() => AppDatabase.forTesting(NativeDatabase.memory());

/// A seeder over [db]. The imported catalog is left out of the common path on
/// purpose — see [seededTestDb].
DatabaseSeeder testSeeder(AppDatabase db) => DatabaseSeeder(
      db.exerciseDao,
      ExerciseCatalogImporter(db.exerciseDao, db.metaDao),
      FoodCatalogImporter(db.foodDao, db.metaDao),
    );

/// Seeds the curated catalog into a test db and returns it.
///
/// The 1,200-row imported catalog is marked as already-imported first, so the
/// seeder skips it: tests look exercises up by name, and the imported catalog
/// carries names close enough to the curated ones to make that ambiguous — on
/// top of making every test that touches a database noticeably slower. Tests
/// that want the real import should call [ExerciseCatalogImporter] themselves.
Future<AppDatabase> seededTestDb() async {
  final db = newTestDb();
  // Derived from the importers' own schema constants, not a loose string: the
  // food importer gates on the schema prefix, so a hand-written sentinel stops
  // matching the moment that bumps — and every test without a Flutter binding
  // then dies reading the asset.
  await db.metaDao.set(ExerciseCatalogImporter.versionKey, 'skipped-in-tests');
  await db.metaDao.set(FoodCatalogImporter.versionKey,
      '${FoodCatalogImporter.catalogSchema}:skipped-in-tests');
  await testSeeder(db).ensureSeeded();
  return db;
}

/// A settings repository over [db] (or a throwaway db when the test doesn't
/// care about preferences and only needs the dependency satisfied).
SettingsRepository testSettings([AppDatabase? db]) =>
    SettingsRepository((db ?? newTestDb()).settingsDao);

/// No-op notification service so repository tests don't touch platform channels.
class FakeNotificationService extends NotificationService {
  int scheduleCalls = 0;
  int cancelCalls = 0;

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
  }) async {
    scheduleCalls++;
  }

  @override
  Future<void> cancelReminders(String templateId) async {
    cancelCalls++;
  }
}
