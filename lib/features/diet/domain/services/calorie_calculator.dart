import 'dart:math' as math;

import '../../../../core/enums/enums.dart';

/// Turns body stats into a maintenance figure and a sensible macro split.
///
/// Nothing here decides what the user eats — it only produces the starting
/// numbers the goal screen shows. The committed target is always the user's
/// own input, because they know their training and their appetite.
abstract final class CalorieCalculator {
  /// Mifflin-St Jeor basal metabolic rate, the most accurate of the common
  /// predictive equations for people who aren't very lean.
  static double bmr({
    required double weightKg,
    required double heightCm,
    required int age,
    required Gender gender,
  }) {
    final base = (10 * weightKg) + (6.25 * heightCm) - (5 * age);
    return gender == Gender.male ? base + 5 : base - 161;
  }

  /// Maintenance calories — BMR scaled by day-to-day activity.
  static int maintenance({
    required double weightKg,
    required double heightCm,
    required int age,
    required Gender gender,
    required ActivityLevel activity,
  }) {
    final value = bmr(
          weightKg: weightKg,
          heightCm: heightCm,
          age: age,
          gender: gender,
        ) *
        activity.multiplier;
    // Rounded to 10 kcal: the equation's error bars are far wider than that,
    // and a figure like "2,803" implies a precision it doesn't have.
    return (value / 10).round() * 10;
  }

  /// A starting target for [direction], which the user then overrides.
  static int suggestedTarget(int maintenanceCalories, GoalDirection direction) {
    return math.max(1200, maintenanceCalories + direction.suggestedOffset);
  }

  /// Splits [targetCalories] into grams of protein, carbs and fat.
  ///
  /// Protein is set per kilogram of bodyweight rather than as a percentage —
  /// it's what the research supports, and a percentage of a cutting target
  /// would drop protein exactly when it matters most. Fat takes a quarter of
  /// the calories; carbs get whatever is left.
  static MacroSplit macros({
    required int targetCalories,
    required double weightKg,
    double proteinPerKg = 1.8,
    double fatFraction = 0.25,
  }) {
    final protein = (weightKg * proteinPerKg).round();
    final fat = (targetCalories * fatFraction / 9).round();
    final remaining = targetCalories - (protein * 4) - (fat * 9);
    // A very low target against a heavy bodyweight can leave nothing for
    // carbs; floor it rather than reporting a negative number.
    final carbs = math.max(0, (remaining / 4).round());
    return MacroSplit(protein: protein, carbs: carbs, fat: fat);
  }
}

class MacroSplit {
  const MacroSplit({
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final int protein;
  final int carbs;
  final int fat;

  int get calories => protein * 4 + carbs * 4 + fat * 9;
}
