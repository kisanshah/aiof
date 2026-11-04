import 'dart:math' as math;

import '../../../core/database/app_database.dart';
import '../../../core/enums/enums.dart';

/// What has been eaten on one day, rolled up from its entries.
class DayTotals {
  const DayTotals({
    this.calories = 0,
    this.protein = 0,
    this.carbs = 0,
    this.fat = 0,
  });

  factory DayTotals.of(Iterable<MealLogEntry> entries) {
    var calories = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0;
    for (final e in entries) {
      calories += e.calories;
      protein += e.protein;
      carbs += e.carbs;
      fat += e.fat;
    }
    return DayTotals(
        calories: calories, protein: protein, carbs: carbs, fat: fat);
  }

  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  bool get isEmpty => calories == 0 && protein == 0 && carbs == 0 && fat == 0;

  /// 0–1 for the progress bar. Clamped, so a big day doesn't overflow the
  /// track — the number beside it still tells the truth.
  double progressToward(num target) =>
      target <= 0 ? 0 : (calories / target).clamp(0.0, 1.0);

  /// Calories still available. Negative once the target is passed, which the
  /// UI shows as "over" rather than hiding.
  double remainingOf(num target) => target - calories;
}

/// Entries grouped into the day's meal slots, in slot order.
Map<MealType, List<MealLogEntry>> groupByMeal(Iterable<MealLogEntry> entries) {
  final grouped = <MealType, List<MealLogEntry>>{
    for (final meal in MealType.values) meal: <MealLogEntry>[],
  };
  for (final entry in entries) {
    grouped[entry.mealType]!.add(entry);
  }
  return grouped;
}

/// Rounds a serving count for display: whole numbers stay whole, halves keep
/// one decimal ("4", "1.5").
String formatServings(double servings) {
  if (servings == servings.roundToDouble()) return servings.toInt().toString();
  return servings.toStringAsFixed(1);
}

/// Grams or millilitres in one serving of a weighed or poured food.
///
/// The catalog measures those per 100, so a logged `servings` of 1.5 means
/// 150 g. Countable foods are per piece and need no conversion.
const double kWeighedServing = 100;

/// Whether [unit] is measured rather than counted.
bool isMeasuredUnit(String unit) => unit == 'g' || unit == 'ml';

/// How much of a food an entry represents, in its own unit.
double amountOf(double servings, String unit) =>
    isMeasuredUnit(unit) ? servings * kWeighedServing : servings;

/// "150 g", "250 ml", "4 pieces" — the amount as the user would say it.
///
/// Anything with an unrecognised unit falls back to "n × label", which keeps
/// entries logged before the catalog moved to real units readable.
String formatAmount(double servings, String unit) {
  if (isMeasuredUnit(unit)) {
    return '${amountOf(servings, unit).round()} $unit';
  }
  if (unit == 'piece') {
    return servings == 1 ? '1 piece' : '${formatServings(servings)} pieces';
  }
  return '${formatServings(servings)} × $unit';
}

/// The inverse of [amountOf] — what to store for a typed amount.
double servingsForAmount(double amount, String unit) =>
    isMeasuredUnit(unit) ? amount / kWeighedServing : amount;

/// Calories are never shown with decimals — the underlying data is a home-style
/// estimate and a figure like "416.4" implies precision it does not have.
int roundCalories(double value) => math.max(0, value.round());
