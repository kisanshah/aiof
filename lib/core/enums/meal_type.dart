/// Daily meal timeline slots.
enum MealType {
  breakfast,
  lunch,
  snack,
  dinner;

  String get label {
    switch (this) {
      case MealType.breakfast:
        return 'Breakfast';
      case MealType.lunch:
        return 'Lunch';
      case MealType.snack:
        return 'Snacks';
      case MealType.dinner:
        return 'Dinner';
    }
  }

  String get emoji {
    switch (this) {
      case MealType.breakfast:
        return '🍳';
      case MealType.lunch:
        return '🥗';
      case MealType.snack:
        return '⚡';
      case MealType.dinner:
        return '🍲';
    }
  }

  int get orderIndex {
    switch (this) {
      case MealType.breakfast:
        return 0;
      case MealType.lunch:
        return 1;
      case MealType.snack:
        return 2;
      case MealType.dinner:
        return 3;
    }
  }
}
