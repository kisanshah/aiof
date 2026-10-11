import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/core/settings/settings.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_helpers.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository repo;

  setUp(() {
    db = newTestDb();
    repo = SettingsRepository(db.settingsDao);
  });
  tearDown(() => db.close());

  group('SettingsRepository', () {
    test('creates the singleton row with defaults on first load', () async {
      final settings = await repo.load();

      expect(settings.themeMode, AppThemeMode.system);
      expect(settings.unitSystem, UnitSystem.metric);
      expect(settings.restTimerSeconds, 90);
      expect(settings.autoStartRestTimer, isTrue);
      expect(settings.hapticsEnabled, isTrue);
      expect(settings.notificationsEnabled, isTrue);
      expect(settings.displayName, isNull);
    });

    test('load is idempotent — it never stacks rows', () async {
      await repo.load();
      await repo.load();

      final rows = await db.select(db.userSettings).get();
      expect(rows, hasLength(1));
    });

    test('a write before any read still creates the row', () async {
      await repo.setThemeMode(AppThemeMode.dark);

      expect((await repo.load()).themeMode, AppThemeMode.dark);
    });

    test('each setter persists only its own field', () async {
      await repo.load();
      await repo.setUnitSystem(UnitSystem.imperial);
      await repo.setRestTimerSeconds(150);

      final settings = await repo.load();
      expect(settings.unitSystem, UnitSystem.imperial);
      expect(settings.restTimerSeconds, 150);
      // Untouched fields keep their defaults.
      expect(settings.themeMode, AppThemeMode.system);
      expect(settings.hapticsEnabled, isTrue);
    });

    test('saveProfile writes the whole block, including clears', () async {
      await repo.saveProfile(
        displayName: 'Kisan',
        heightCm: 175,
        birthYear: 1995,
        gender: Gender.male,
      );

      var settings = await repo.load();
      expect(settings.displayName, 'Kisan');
      expect(settings.heightCm, 175);
      expect(settings.birthYear, 1995);
      expect(settings.gender, Gender.male);
      expect(settings.hasProfile, isTrue);

      await repo.saveProfile(
        displayName: null,
        heightCm: null,
        birthYear: null,
        gender: null,
      );

      settings = await repo.load();
      expect(settings.displayName, isNull);
      expect(settings.heightCm, isNull);
      expect(settings.hasProfile, isFalse);
    });

    test('resetToDefaults restores preferences and clears the profile',
        () async {
      await repo.setThemeMode(AppThemeMode.dark);
      await repo.setRestTimerSeconds(240);
      await repo.saveProfile(
        displayName: 'Kisan',
        heightCm: 175,
        birthYear: 1995,
        gender: Gender.male,
      );

      await repo.resetToDefaults();

      final settings = await repo.load();
      expect(settings.themeMode, AppThemeMode.system);
      expect(settings.restTimerSeconds, 90);
      expect(settings.displayName, isNull);
    });

    test('watch emits on every change', () async {
      await repo.load();
      final seen = <AppThemeMode>[];
      final sub = repo.watch().listen((s) => seen.add(s.themeMode));

      await repo.setThemeMode(AppThemeMode.dark);
      await repo.setThemeMode(AppThemeMode.light);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      await sub.cancel();

      expect(seen, contains(AppThemeMode.dark));
      expect(seen.last, AppThemeMode.light);
    });
  });

  group('AppSettings', () {
    test('ageAt derives from the birth year', () {
      const settings = AppSettings(birthYear: 1995);
      expect(settings.ageAt(DateTime(2026, 6, 1)), 31);
    });

    test('ageAt is null without a birth year', () {
      expect(AppSettings.defaults.ageAt(DateTime(2026)), isNull);
    });

    test('restDuration mirrors restTimerSeconds', () {
      const settings = AppSettings(restTimerSeconds: 120);
      expect(settings.restDuration, const Duration(minutes: 2));
    });
  });

  group('UnitSystem', () {
    test('metric is a passthrough', () {
      expect(UnitSystem.metric.toDisplayWeight(80), 80);
      expect(UnitSystem.metric.toStorageWeight(80), 80);
      expect(UnitSystem.metric.toDisplayLength(175), 175);
    });

    test('imperial round-trips without drift', () {
      const kg = 82.5;
      final lb = UnitSystem.imperial.toDisplayWeight(kg);
      expect(lb, closeTo(181.88, 0.01));
      expect(UnitSystem.imperial.toStorageWeight(lb), closeTo(kg, 1e-9));

      const cm = 175.0;
      final inches = UnitSystem.imperial.toDisplayLength(cm);
      expect(inches, closeTo(68.9, 0.1));
      expect(UnitSystem.imperial.toStorageLength(inches), closeTo(cm, 1e-9));
    });

    test('unit suffixes match the system', () {
      expect(UnitSystem.metric.weightUnit, 'kg');
      expect(UnitSystem.metric.lengthUnit, 'cm');
      expect(UnitSystem.imperial.weightUnit, 'lb');
      expect(UnitSystem.imperial.lengthUnit, 'in');
    });
  });
}
