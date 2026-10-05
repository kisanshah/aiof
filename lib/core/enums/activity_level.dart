/// Daily physical activity multiplier level for TDEE calculation.
enum ActivityLevel {
  sedentary,
  moderate,
  veryActive;

  String get label {
    switch (this) {
      case ActivityLevel.sedentary:
        return 'Sedentary';
      case ActivityLevel.moderate:
        return 'Moderate';
      case ActivityLevel.veryActive:
        return 'Very Active';
    }
  }

  String get description {
    switch (this) {
      case ActivityLevel.sedentary:
        return 'Desk job, light walking, <3 workouts/wk';
      case ActivityLevel.moderate:
        return 'Regular training (3–5 workouts/wk)';
      case ActivityLevel.veryActive:
        return 'Physical job or 6+ intense sessions/wk';
    }
  }

  double get multiplier {
    switch (this) {
      case ActivityLevel.sedentary:
        return 1.20;
      case ActivityLevel.moderate:
        return 1.45;
      case ActivityLevel.veryActive:
        return 1.70;
    }
  }
}
