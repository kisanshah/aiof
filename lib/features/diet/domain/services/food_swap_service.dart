import '../models/food.dart';

/// A calculated food swap alternative matching the target macronutrient.
class FoodSwapOption {
  const FoodSwapOption({
    required this.food,
    required this.amount,
    required this.matchedMacro,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final Food food;
  final double amount;
  final String matchedMacro; // 'Protein' or 'Carbs' or 'Fats'
  final int calories;
  final double protein;
  final double carbs;
  final double fat;

  String get displayPortion {
    final amtStr =
        amount == amount.roundToDouble() ? amount.toInt().toString() : amount.toStringAsFixed(1);
    if (food.servingUnit.startsWith('(') || food.servingUnit.contains(amtStr)) {
      return food.servingUnit;
    }
    return '$amtStr ${food.servingUnit}';
  }
}

/// Domain service calculating equal-macro food trades from the user's pantry.
class FoodSwapService {
  const FoodSwapService();

  List<FoodSwapOption> findSwaps({
    required Food sourceFood,
    required double sourceAmount,
    required List<Food> pantryFoods,
  }) {
    final srcProtein = sourceFood.proteinFor(sourceAmount);
    final srcCarbs = sourceFood.carbsFor(sourceAmount);
    final srcFat = sourceFood.fatFor(sourceAmount);

    // Determine primary macro of source
    String primaryMacro;
    if (srcProtein * 4 >= srcCarbs * 4 && srcProtein * 4 >= srcFat * 9) {
      primaryMacro = 'Protein';
    } else if (srcCarbs * 4 >= srcProtein * 4 && srcCarbs * 4 >= srcFat * 9) {
      primaryMacro = 'Carbs';
    } else {
      primaryMacro = 'Fat';
    }

    final List<FoodSwapOption> options = [];

    for (final candidate in pantryFoods) {
      if (candidate.id == sourceFood.id) continue;

      double? candidateAmount;
      if (primaryMacro == 'Protein' && candidate.protein > 0.5) {
        // Calculate amount of candidate to match srcProtein
        candidateAmount = (srcProtein / candidate.protein) * candidate.servingSize;
      } else if (primaryMacro == 'Carbs' && candidate.carbs > 1.0) {
        candidateAmount = (srcCarbs / candidate.carbs) * candidate.servingSize;
      } else if (primaryMacro == 'Fat' && candidate.fat > 0.5) {
        candidateAmount = (srcFat / candidate.fat) * candidate.servingSize;
      }

      if (candidateAmount != null && candidateAmount > 0) {
        options.add(
          FoodSwapOption(
            food: candidate,
            amount: candidateAmount,
            matchedMacro: primaryMacro,
            calories: candidate.caloriesFor(candidateAmount),
            protein: candidate.proteinFor(candidateAmount),
            carbs: candidate.carbsFor(candidateAmount),
            fat: candidate.fatFor(candidateAmount),
          ),
        );
      }
    }

    // Sort by calorie proximity to source food
    final srcCal = sourceFood.caloriesFor(sourceAmount);
    options.sort((a, b) => (a.calories - srcCal).abs().compareTo((b.calories - srcCal).abs()));

    return options.take(6).toList();
  }
}
