/// Which part of the day an entry was logged under.
///
/// Always chosen by the user in the add-food sheet. An earlier version guessed
/// it from the clock, which is wrong for anyone who sits down at night and logs
/// the whole day at once.
enum MealType {
  breakfast,
  lunch,
  dinner,
  snack;

  String get label => switch (this) {
        MealType.breakfast => 'Breakfast',
        MealType.lunch => 'Lunch',
        MealType.dinner => 'Dinner',
        MealType.snack => 'Snack',
      };

}
