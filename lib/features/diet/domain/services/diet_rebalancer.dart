import '../../../../core/enums/enums.dart';

/// Output from the Smart Auto-Rebalancer.
class RebalanceResult {
  const RebalanceResult({
    required this.remainingCalories,
    required this.remainingProtein,
    required this.recommendedNextMealCalories,
    required this.recommendedNextMealProtein,
    required this.nextMealType,
    required this.coachingTip,
    required this.isOverTarget,
  });

  final int remainingCalories;
  final double remainingProtein;
  final int recommendedNextMealCalories;
  final double recommendedNextMealProtein;
  final MealType? nextMealType;
  final String coachingTip;
  final bool isOverTarget;
}

/// Domain service that dynamically recalculates remaining meal budgets to prevent diet guilt.
class DietRebalancer {
  const DietRebalancer();

  RebalanceResult calculate({
    required int targetCalories,
    required int targetProtein,
    required int consumedCalories,
    required double consumedProtein,
    required Set<MealType> completedMealTypes,
  }) {
    final remainingCal = targetCalories - consumedCalories;
    final remainingP = (targetProtein - consumedProtein).clamp(0.0, 300.0);
    final isOverTarget = remainingCal < 0;

    // Determine upcoming uncompleted meal slots
    final allSlots = [MealType.breakfast, MealType.lunch, MealType.snack, MealType.dinner];
    final remainingSlots = allSlots.where((s) => !completedMealTypes.contains(s)).toList();

    if (remainingSlots.isEmpty) {
      if (isOverTarget) {
        return RebalanceResult(
          remainingCalories: remainingCal,
          remainingProtein: remainingP,
          recommendedNextMealCalories: 0,
          recommendedNextMealProtein: 0,
          nextMealType: null,
          coachingTip: 'All meals logged today. You ended slightly above target (${consumedCalories - targetCalories} kcal) — perfectly fine for muscle recovery!',
          isOverTarget: true,
        );
      } else {
        return RebalanceResult(
          remainingCalories: remainingCal,
          remainingProtein: remainingP,
          recommendedNextMealCalories: 0,
          recommendedNextMealProtein: 0,
          nextMealType: null,
          coachingTip: 'Outstanding adherence today! Hit all targets within an optimal range.',
          isOverTarget: false,
        );
      }
    }

    final nextMeal = remainingSlots.first;

    // Distribute remaining calories across upcoming slots
    // If Dinner is the only one left: gets 100% of remaining.
    // If Snack and Dinner are left: Snack gets 30%, Dinner gets 70%.
    // If Lunch, Snack, Dinner are left: Lunch gets 45%, Snack gets 20%, Dinner gets 35%.
    double nextMealCalRatio;
    if (remainingSlots.length == 1) {
      nextMealCalRatio = 1.0;
    } else if (remainingSlots.length == 2) {
      nextMealCalRatio = nextMeal == MealType.snack ? 0.30 : 0.70;
    } else {
      nextMealCalRatio = nextMeal == MealType.lunch ? 0.45 : 0.35;
    }

    final nextMealCal = isOverTarget ? 0 : (remainingCal * nextMealCalRatio).round();
    final nextMealP = (remainingP / remainingSlots.length);

    // Formulate intelligent, guilt-free coaching messages
    String tip;
    if (isOverTarget) {
      tip = 'You’ve reached today’s calorie target. For ${nextMeal.label.toLowerCase()}, focus purely on lean protein & hydration (e.g. egg whites or whey).';
    } else if (completedMealTypes.contains(MealType.lunch) && remainingCal < targetCalories * 0.35) {
      tip = 'Hearty lunch! ${nextMeal.label} budget auto-adjusted to $nextMealCal kcal (${nextMealP.toInt()}g Protein) to keep you comfortably on track.';
    } else if (remainingP > 40 && remainingSlots.length <= 2) {
      tip = 'Protein focus recommended for ${nextMeal.label.toLowerCase()}: aim for ~${nextMealP.toInt()}g protein (Chicken, Fish, Paneer, or Whey).';
    } else {
      tip = 'On track! Recommended ${nextMeal.label.toLowerCase()} budget: $nextMealCal kcal with ~${nextMealP.toInt()}g protein.';
    }

    return RebalanceResult(
      remainingCalories: remainingCal,
      remainingProtein: remainingP,
      recommendedNextMealCalories: nextMealCal,
      recommendedNextMealProtein: nextMealP,
      nextMealType: nextMeal,
      coachingTip: tip,
      isOverTarget: isOverTarget,
    );
  }
}
