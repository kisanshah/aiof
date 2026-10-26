import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../enums/enums.dart';
import 'app_settings.dart';
import 'settings_repository.dart';

/// App-wide settings holder. Registered as a singleton and provided *above*
/// `MaterialApp` so theme mode and unit choices reach every route, sheet and
/// dialog without threading them through constructors.
@lazySingleton
class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._repository) : super(AppSettings.defaults);

  final SettingsRepository _repository;
  StreamSubscription<AppSettings>? _sub;

  /// Loads the persisted row and then keeps the state live off the DB stream.
  Future<void> load() async {
    emit(await _repository.load());
    await _sub?.cancel();
    _sub = _repository.watch().listen(emit);
  }

  Future<void> setThemeMode(AppThemeMode mode) =>
      _repository.setThemeMode(mode);

  Future<void> setUnitSystem(UnitSystem system) =>
      _repository.setUnitSystem(system);

  Future<void> setRestTimerSeconds(int seconds) =>
      _repository.setRestTimerSeconds(seconds.clamp(15, 600));

  Future<void> setAutoStartRestTimer(bool value) =>
      _repository.setAutoStartRestTimer(value);

  Future<void> setHapticsEnabled(bool value) =>
      _repository.setHapticsEnabled(value);

  Future<void> setWeeklyWorkoutGoal(int value) =>
      _repository.setWeeklyWorkoutGoal(value.clamp(1, 14));

  Future<void> setNotificationsEnabled(bool value) =>
      _repository.setNotificationsEnabled(value);

  Future<void> setRestTimerAlertEnabled(bool value) =>
      _repository.setRestTimerAlertEnabled(value);

  Future<void> setDietEnabled(bool value) =>
      _repository.setDietEnabled(value);

  Future<void> saveProfile({
    String? displayName,
    double? heightCm,
    int? birthYear,
    Gender? gender,
  }) {
    return _repository.saveProfile(
      displayName: displayName,
      heightCm: heightCm,
      birthYear: birthYear,
      gender: gender,
    );
  }

  Future<void> resetToDefaults() => _repository.resetToDefaults();

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}

/// Ergonomic access to the live settings from any widget below the provider.
extension SettingsContext on BuildContext {
  /// Rebuilds the caller whenever any preference changes.
  AppSettings get settings => watch<SettingsCubit>().state;

  /// The active display unit system. Prefer this over reading [settings]
  /// wholesale when only units matter.
  UnitSystem get units =>
      select<SettingsCubit, UnitSystem>((c) => c.state.unitSystem);

  /// One-shot read that does *not* subscribe — for callbacks and handlers.
  AppSettings get settingsOnce => read<SettingsCubit>().state;
}

/// Maps the persisted preference onto Flutter's [ThemeMode].
extension AppThemeModeX on AppThemeMode {
  ThemeMode get material => switch (this) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      };
}
