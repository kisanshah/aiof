/// Which way the user wants their weight to go. Only used to suggest a starting
/// target — the calorie number they commit to is always their own.
enum GoalDirection {
  lose,
  maintain,
  gain;

  String get label => switch (this) {
        GoalDirection.lose => 'Lose',
        GoalDirection.maintain => 'Maintain',
        GoalDirection.gain => 'Gain',
      };

  String get description => switch (this) {
        GoalDirection.lose => 'Eat below maintenance',
        GoalDirection.maintain => 'Hold your current weight',
        GoalDirection.gain => 'Eat above maintenance',
      };

  /// Calories to suggest on top of maintenance. Deliberately gentle: a 500 kcal
  /// swing is a crash diet or a dirty bulk, and both get abandoned.
  int get suggestedOffset => switch (this) {
        GoalDirection.lose => -400,
        GoalDirection.maintain => 0,
        GoalDirection.gain => 300,
      };
}
