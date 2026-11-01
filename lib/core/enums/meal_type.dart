/// Which part of the day an entry was logged under.
///
/// The add-food flow never asks for this — it is inferred from the clock and
/// stays editable, because people often log a whole day in one sitting and a
/// required choice there is pure friction.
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

  /// The slot a new entry defaults to at [hour] (0–23).
  static MealType forHour(int hour) {
    if (hour < 11) return MealType.breakfast;
    if (hour < 16) return MealType.lunch;
    if (hour < 22) return MealType.dinner;
    return MealType.snack;
  }
}
