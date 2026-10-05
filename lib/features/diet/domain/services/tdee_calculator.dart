import 'dart:math' as math;

import '../../../../core/enums/enums.dart';

/// Output results from the TDEE & macro calculator.
class CalculatedTargets {
  const CalculatedTargets({
    required this.bmr,
    required this.tdee,
    required this.targetCalories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
  });

  final int bmr;
  final int tdee;
  final int targetCalories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;

  /// Total calories recalculated from the macro breakdown.
  int get macroCalories => (proteinGrams * 4) + (carbsGrams * 4) + (fatGrams * 9);
}

/// Pure domain service calculating BMR, TDEE, and macro splits.
class TdeeCalculator {
  const TdeeCalculator();

  /// Computes daily targets using Mifflin-St Jeor and athletic macro allocation.
  CalculatedTargets calculate({
    required double weightKg,
    required ActivityLevel activity,
    required DietGoalType goal,
    Gender gender = Gender.male,
    int age = 26,
    double heightCm = 175.0,
  }) {
    // 1. Mifflin-St Jeor BMR
    // Men: (10 * w) + (6.25 * h) - (5 * age) + 5
    // Women: (10 * w) + (6.25 * h) - (5 * age) - 161
    final double baseBmr = (10 * weightKg) + (6.25 * heightCm) - (5 * age);
    final double rawBmr = gender == Gender.male ? baseBmr + 5 : baseBmr - 161;
    final int bmr = math.max(1000, rawBmr.round());

    // 2. TDEE = BMR * Activity Multiplier
    final int tdee = (bmr * activity.multiplier).round();

    // 3. Goal Adjustment
    int targetCalories;
    switch (goal) {
      case DietGoalType.cut:
        targetCalories = tdee - 450; // Moderate sustainable deficit (~0.4-0.5kg/wk)
        break;
      case DietGoalType.maintain:
        targetCalories = tdee;
        break;
      case DietGoalType.bulk:
        targetCalories = tdee + 300; // Lean muscle-building surplus
        break;
      case DietGoalType.custom:
        targetCalories = tdee;
        break;
    }
    // Floor safety limit
    targetCalories = math.max(1200, targetCalories);

    // 4. Macro Allocation
    // Protein: 2.0g per kg bodyweight (standard for lifting/resistance training)
    final int proteinGrams = math.max(60, (weightKg * 2.0).round());
    final int proteinCalories = proteinGrams * 4;

    // Fat: 0.8g per kg bodyweight (hormonal floor)
    final int fatGrams = math.max(40, (weightKg * 0.8).round());
    final int fatCalories = fatGrams * 9;

    // Carbs: Remainder of calories
    final int remainingCalories = targetCalories - (proteinCalories + fatCalories);
    final int carbsGrams = math.max(30, (remainingCalories / 4).round());

    // Re-align target calories exactly to sum of macros to prevent rounding discrepancy
    final int adjustedCalories = (proteinGrams * 4) + (carbsGrams * 4) + (fatGrams * 9);

    return CalculatedTargets(
      bmr: bmr,
      tdee: tdee,
      targetCalories: adjustedCalories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
    );
  }
}
