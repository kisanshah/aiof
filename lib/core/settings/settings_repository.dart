import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../database/app_database.dart';
import '../database/daos/settings_dao.dart';
import '../enums/enums.dart';
import 'app_settings.dart';

/// Reads and writes the singleton settings row, translating between the Drift
/// entry and the [AppSettings] value object the UI works with.
@lazySingleton
class SettingsRepository {
  SettingsRepository(this._dao);

  final SettingsDao _dao;

  int get _now => DateTime.now().millisecondsSinceEpoch;

  Future<AppSettings> load() async {
    final entry = await _dao.readOrCreate(now: _now);
    return AppSettings.fromEntry(entry);
  }

  /// Emits whenever any preference changes. Falls back to [AppSettings.defaults]
  /// while the row has not been created yet.
  Stream<AppSettings> watch() {
    return _dao.watch().map(
          (entry) =>
              entry == null ? AppSettings.defaults : AppSettings.fromEntry(entry),
        );
  }

  Future<void> setThemeMode(AppThemeMode mode) =>
      _write(UserSettingsCompanion(themeMode: Value(mode)));

  Future<void> setUnitSystem(UnitSystem system) =>
      _write(UserSettingsCompanion(unitSystem: Value(system)));

  Future<void> setRestTimerSeconds(int seconds) =>
      _write(UserSettingsCompanion(restTimerSeconds: Value(seconds)));

  Future<void> setAutoStartRestTimer(bool value) =>
      _write(UserSettingsCompanion(autoStartRestTimer: Value(value)));

  Future<void> setHapticsEnabled(bool value) =>
      _write(UserSettingsCompanion(hapticsEnabled: Value(value)));

  Future<void> setWeeklyWorkoutGoal(int value) =>
      _write(UserSettingsCompanion(weeklyWorkoutGoal: Value(value)));

  Future<void> setNotificationsEnabled(bool value) =>
      _write(UserSettingsCompanion(notificationsEnabled: Value(value)));

  Future<void> setRestTimerAlertEnabled(bool value) =>
      _write(UserSettingsCompanion(restTimerAlertEnabled: Value(value)));

  Future<void> setDietEnabled(bool value) =>
      _write(UserSettingsCompanion(dietEnabled: Value(value)));

  /// Writes the profile block in one go. Passing `null` for a field clears it,
  /// which is why this takes the whole block rather than per-field setters.
  Future<void> saveProfile({
    required String? displayName,
    required double? heightCm,
    required int? birthYear,
    required Gender? gender,
  }) {
    return _write(
      UserSettingsCompanion(
        displayName: Value(displayName),
        heightCm: Value(heightCm),
        birthYear: Value(birthYear),
        gender: Value(gender),
      ),
    );
  }

  Future<void> resetToDefaults() => _dao.resetToDefaults(now: _now);

  Future<void> _write(UserSettingsCompanion patch) {
    return _dao.save(
      patch.copyWith(updatedAt: Value(_now)),
      now: _now,
    );
  }
}
