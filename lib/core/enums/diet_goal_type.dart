/// Nutritional goal profile type.
enum DietGoalType {
  cut,
  maintain,
  bulk,
  custom;

  String get label {
    switch (this) {
      case DietGoalType.cut:
        return 'Fat Loss';
      case DietGoalType.maintain:
        return 'Maintain';
      case DietGoalType.bulk:
        return 'Build Mass';
      case DietGoalType.custom:
        return 'Custom';
    }
  }

  String get subtitle {
    switch (this) {
      case DietGoalType.cut:
        return 'Moderate calorie deficit (~450 kcal)';
      case DietGoalType.maintain:
        return 'Hold current weight & recomposition';
      case DietGoalType.bulk:
        return 'Controlled calorie surplus (~300 kcal)';
      case DietGoalType.custom:
        return 'User-specified custom macro targets';
    }
  }
}
