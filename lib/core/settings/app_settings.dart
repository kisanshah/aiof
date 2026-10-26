import 'package:equatable/equatable.dart';

import '../database/app_database.dart';
import '../enums/enums.dart';

/// Immutable snapshot of every app preference plus the lightweight profile.
/// Mirrors the single `user_settings` row; defaults here are the source of
/// truth for a fresh install.
class AppSettings extends Equatable {
  const AppSettings({
    this.themeMode = AppThemeMode.system,
    this.unitSystem = UnitSystem.metric,
    this.restTimerSeconds = 90,
    this.autoStartRestTimer = true,
    this.hapticsEnabled = true,
    this.weeklyWorkoutGoal = 4,
    this.notificationsEnabled = true,
    this.restTimerAlertEnabled = true,
    this.dietEnabled = false,
    this.displayName,
    this.heightCm,
    this.birthYear,
    this.gender,
  });

  factory AppSettings.fromEntry(UserSettingsEntry e) => AppSettings(
        themeMode: e.themeMode,
        unitSystem: e.unitSystem,
        restTimerSeconds: e.restTimerSeconds,
        autoStartRestTimer: e.autoStartRestTimer,
        hapticsEnabled: e.hapticsEnabled,
        weeklyWorkoutGoal: e.weeklyWorkoutGoal,
        notificationsEnabled: e.notificationsEnabled,
        restTimerAlertEnabled: e.restTimerAlertEnabled,
        dietEnabled: e.dietEnabled,
        displayName: e.displayName,
        heightCm: e.heightCm,
        birthYear: e.birthYear,
        gender: e.gender,
      );

  static const AppSettings defaults = AppSettings();

  final AppThemeMode themeMode;
  final UnitSystem unitSystem;

  final int restTimerSeconds;
  final bool autoStartRestTimer;
  final bool hapticsEnabled;
  final int weeklyWorkoutGoal;

  final bool notificationsEnabled;
  final bool restTimerAlertEnabled;
  final bool dietEnabled;

  final String? displayName;
  final double? heightCm;
  final int? birthYear;
  final Gender? gender;

  /// Rest timer as a [Duration] for the live-workout engine.
  Duration get restDuration => Duration(seconds: restTimerSeconds);

  /// Whether enough profile fields are filled to pre-seed a diet goal.
  bool get hasProfile => heightCm != null && birthYear != null && gender != null;

  /// Age in whole years, derived from [birthYear] against [now].
  int? ageAt(DateTime now) =>
      birthYear == null ? null : now.year - birthYear!;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    UnitSystem? unitSystem,
    int? restTimerSeconds,
    bool? autoStartRestTimer,
    bool? hapticsEnabled,
    int? weeklyWorkoutGoal,
    bool? notificationsEnabled,
    bool? restTimerAlertEnabled,
    bool? dietEnabled,
    String? displayName,
    double? heightCm,
    int? birthYear,
    Gender? gender,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      unitSystem: unitSystem ?? this.unitSystem,
      restTimerSeconds: restTimerSeconds ?? this.restTimerSeconds,
      autoStartRestTimer: autoStartRestTimer ?? this.autoStartRestTimer,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      weeklyWorkoutGoal: weeklyWorkoutGoal ?? this.weeklyWorkoutGoal,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      restTimerAlertEnabled:
          restTimerAlertEnabled ?? this.restTimerAlertEnabled,
      dietEnabled: dietEnabled ?? this.dietEnabled,
      displayName: displayName ?? this.displayName,
      heightCm: heightCm ?? this.heightCm,
      birthYear: birthYear ?? this.birthYear,
      gender: gender ?? this.gender,
    );
  }

  @override
  List<Object?> get props => [
        themeMode,
        unitSystem,
        restTimerSeconds,
        autoStartRestTimer,
        hapticsEnabled,
        weeklyWorkoutGoal,
        notificationsEnabled,
        restTimerAlertEnabled,
        dietEnabled,
        displayName,
        heightCm,
        birthYear,
        gender,
      ];
}
