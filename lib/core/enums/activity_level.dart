/// Day-to-day activity, used to turn a BMR into a maintenance calorie figure.
enum ActivityLevel {
  sedentary,
  light,
  moderate,
  active,
  veryActive;

  String get label => switch (this) {
        ActivityLevel.sedentary => 'Sedentary',
        ActivityLevel.light => 'Lightly active',
        ActivityLevel.moderate => 'Moderately active',
        ActivityLevel.active => 'Active',
        ActivityLevel.veryActive => 'Very active',
      };

  String get description => switch (this) {
        ActivityLevel.sedentary => 'Desk job, little exercise',
        ActivityLevel.light => 'Training 1–2 days a week',
        ActivityLevel.moderate => 'Training 3–5 days a week',
        ActivityLevel.active => 'Training 6–7 days a week',
        ActivityLevel.veryActive => 'Hard training or a physical job',
      };

  /// Harris–Benedict style multiplier applied to BMR.
  double get multiplier => switch (this) {
        ActivityLevel.sedentary => 1.2,
        ActivityLevel.light => 1.375,
        ActivityLevel.moderate => 1.55,
        ActivityLevel.active => 1.725,
        ActivityLevel.veryActive => 1.9,
      };
}
