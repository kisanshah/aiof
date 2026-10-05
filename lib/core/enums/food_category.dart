import 'package:flutter/material.dart';

/// Categories of foods and ingredients in the nutrition catalog.
enum FoodCategory {
  protein,
  carb,
  fat,
  dairy,
  fruitVegetable,
  dish,
  snack;

  String get label {
    switch (this) {
      case FoodCategory.protein:
        return 'Proteins';
      case FoodCategory.carb:
        return 'Carbs & Grains';
      case FoodCategory.fat:
        return 'Fats & Oils';
      case FoodCategory.dairy:
        return 'Dairy';
      case FoodCategory.fruitVegetable:
        return 'Fruits & Veggies';
      case FoodCategory.dish:
        return 'Dishes & Meals';
      case FoodCategory.snack:
        return 'Snacks & Extras';
    }
  }

  String get emoji {
    switch (this) {
      case FoodCategory.protein:
        return '🍗';
      case FoodCategory.carb:
        return '🥣';
      case FoodCategory.fat:
        return '🫒';
      case FoodCategory.dairy:
        return '🥛';
      case FoodCategory.fruitVegetable:
        return '🥑';
      case FoodCategory.dish:
        return '🍲';
      case FoodCategory.snack:
        return '🍫';
    }
  }

  Color get accentColor {
    switch (this) {
      case FoodCategory.protein:
        return const Color(0xFF2BB57E);
      case FoodCategory.carb:
        return const Color(0xFFE0A94A);
      case FoodCategory.fat:
        return const Color(0xFFE8833A);
      case FoodCategory.dairy:
        return const Color(0xFF4A90E2);
      case FoodCategory.fruitVegetable:
        return const Color(0xFF66BB6A);
      case FoodCategory.dish:
        return const Color(0xFFFF5252);
      case FoodCategory.snack:
        return const Color(0xFFAB47BC);
    }
  }
}
