/// Coarse grouping used to filter the food catalog.
enum FoodCategory {
  staple,
  protein,
  vegetable,
  fruit,
  dairy,
  snack,
  drink,
  supplement,
  other;

  String get label => switch (this) {
        FoodCategory.staple => 'Staples',
        FoodCategory.protein => 'Protein',
        FoodCategory.vegetable => 'Vegetables',
        FoodCategory.fruit => 'Fruit',
        FoodCategory.dairy => 'Dairy',
        FoodCategory.snack => 'Snacks',
        FoodCategory.drink => 'Drinks',
        FoodCategory.supplement => 'Supplements',
        FoodCategory.other => 'Other',
      };
}
