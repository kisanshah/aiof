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
    this.hapticsEnabled = true,
    this.weeklyWorkoutGoal = 4,
    this.notificationsEnabled = true,
    this.dietEnabled = false,
    this.displayName,
    this.heightCm,
    this.birthYear,
    this.gender,
  });

  factory AppSettings.fromEntry(UserSettingsEntry e) => AppSettings(
        themeMode: e.themeMode,
        unitSystem: e.unitSystem,
        hapticsEnabled: e.hapticsEnabled,
        weeklyWorkoutGoal: e.weeklyWorkoutGoal,
        notificationsEnabled: e.notificationsEnabled,
        dietEnabled: e.dietEnabled,
        displayName: e.displayName,
        heightCm: e.heightCm,
        birthYear: e.birthYear,
        gender: e.gender,
      );

  static const AppSettings defaults = AppSettings();

  final AppThemeMode themeMode;
  final UnitSystem unitSystem;

  final bool hapticsEnabled;
  final int weeklyWorkoutGoal;

  final bool notificationsEnabled;
  final bool dietEnabled;

  final String? displayName;
  final double? heightCm;
  final int? birthYear;
  final Gender? gender;

  /// Whether enough profile fields are filled to pre-seed a diet goal.
  bool get hasProfile => heightCm != null && birthYear != null && gender != null;

  /// Age in whole years, derived from [birthYear] against [now].
  int? ageAt(DateTime now) =>
      birthYear == null ? null : now.year - birthYear!;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    UnitSystem? unitSystem,
    bool? hapticsEnabled,
    int? weeklyWorkoutGoal,
    bool? notificationsEnabled,
    bool? dietEnabled,
    String? displayName,
    double? heightCm,
    int? birthYear,
    Gender? gender,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      unitSystem: unitSystem ?? this.unitSystem,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      weeklyWorkoutGoal: weeklyWorkoutGoal ?? this.weeklyWorkoutGoal,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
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
        hapticsEnabled,
        weeklyWorkoutGoal,
        notificationsEnabled,
        dietEnabled,
        displayName,
        heightCm,
        birthYear,
        gender,
      ];
}
