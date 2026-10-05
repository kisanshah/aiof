import 'package:aiof/core/enums/food_category.dart';
import 'package:aiof/features/diet/domain/models/food.dart';
import 'package:aiof/features/diet/domain/services/food_swap_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const service = FoodSwapService();

  final chickenBreast = Food(
    id: 'chicken-breast',
    name: 'Chicken Breast',
    category: FoodCategory.protein,
    servingSize: 100,
    servingUnit: 'g',
    calories: 165,
    protein: 31,
    carbs: 0,
    fat: 3.6,
    isInPantry: true,
    createdAt: 0,
  );

  final tofu = Food(
    id: 'tofu-firm',
    name: 'Firm Tofu',
    category: FoodCategory.protein,
    servingSize: 100,
    servingUnit: 'g',
    calories: 144,
    protein: 17,
    carbs: 3,
    fat: 8,
    isInPantry: true,
    createdAt: 0,
  );

  final whiteRice = Food(
    id: 'white-rice',
    name: 'Cooked White Rice',
    category: FoodCategory.carb,
    servingSize: 100,
    servingUnit: 'g',
    calories: 130,
    protein: 2.7,
    carbs: 28,
    fat: 0.3,
    isInPantry: true,
    createdAt: 0,
  );

  final sweetPotato = Food(
    id: 'sweet-potato',
    name: 'Sweet Potato',
    category: FoodCategory.carb,
    servingSize: 100,
    servingUnit: 'g',
    calories: 86,
    protein: 1.6,
    carbs: 20,
    fat: 0.1,
    isInPantry: true,
    createdAt: 0,
  );

  test('swaps protein source for equivalent protein alternative', () {
    // 100g chicken breast has 31g protein
    final swaps = service.findSwaps(
      sourceFood: chickenBreast,
      sourceAmount: 100,
      pantryFoods: [chickenBreast, tofu, whiteRice],
    );

    expect(swaps.isNotEmpty, true);
    final tofuSwap = swaps.firstWhere((s) => s.food.id == tofu.id);
    expect(tofuSwap.matchedMacro, 'Protein');
    // 31g / 17g * 100g =~ 182g tofu
    expect(tofuSwap.amount, closeTo(182.35, 1.0));
    expect(tofuSwap.protein, closeTo(31.0, 0.5));
  });

  test('swaps carb source for equivalent carb alternative', () {
    // 100g rice has 28g carbs
    final swaps = service.findSwaps(
      sourceFood: whiteRice,
      sourceAmount: 100,
      pantryFoods: [whiteRice, sweetPotato, chickenBreast],
    );

    expect(swaps.isNotEmpty, true);
    final potatoSwap = swaps.firstWhere((s) => s.food.id == sweetPotato.id);
    expect(potatoSwap.matchedMacro, 'Carbs');
    // 28g / 20g * 100g = 140g sweet potato
    expect(potatoSwap.amount, closeTo(140.0, 0.5));
    expect(potatoSwap.carbs, closeTo(28.0, 0.5));
  });

  test('excludes source food itself from swaps', () {
    final swaps = service.findSwaps(
      sourceFood: chickenBreast,
      sourceAmount: 100,
      pantryFoods: [chickenBreast],
    );

    expect(swaps.isEmpty, true);
  });
}
