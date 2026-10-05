import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/diet/data/food_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late FoodRepository repo;

  setUp(() async {
    final db = await seededTestDb();
    addTearDown(db.close);
    repo = FoodRepository(db.foodDao, const Uuid());
  });

  test('seeds catalog and retrieves default pantry staples', () async {
    final pantry = await repo.getPantry();
    expect(pantry, isNotEmpty);
    expect(pantry.length, greaterThanOrEqualTo(10));

    final wholeEgg = pantry.firstWhere((f) => f.name.contains('Whole Egg'));
    expect(wholeEgg.category, FoodCategory.protein);
    expect(wholeEgg.calories, 72);
  });

  test('toggles food in and out of pantry', () async {
    final all = await repo.getAll();
    final nonPantryFood = all.firstWhere((f) => !f.isInPantry);

    await repo.togglePantry(nonPantryFood.id, true);
    final updatedPantry = await repo.getPantry();
    expect(updatedPantry.any((f) => f.id == nonPantryFood.id), isTrue);

    await repo.togglePantry(nonPantryFood.id, false);
    final revertedPantry = await repo.getPantry();
    expect(revertedPantry.any((f) => f.id == nonPantryFood.id), isFalse);
  });

  test('creates custom home dish and adds directly to pantry', () async {
    final custom = await repo.createCustomFood(
      name: "Mom's Special Dal",
      category: FoodCategory.dish,
      servingSize: 1,
      servingUnit: 'katori',
      calories: 180,
      protein: 10.0,
      carbs: 26.0,
      fat: 3.5,
    );

    expect(custom.isCustom, isTrue);
    expect(custom.isInPantry, isTrue);
    expect(custom.name, "Mom's Special Dal");

    final pantry = await repo.getPantry();
    expect(pantry.any((f) => f.id == custom.id), isTrue);
  });
}
