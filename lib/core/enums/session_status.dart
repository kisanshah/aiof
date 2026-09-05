/// Lifecycle status of a workout session (Phase 3).
enum SessionStatus {
  active,
  completed,
  discarded;

  String get label => switch (this) {
        SessionStatus.active => 'Active',
        SessionStatus.completed => 'Completed',
        SessionStatus.discarded => 'Discarded',
      };
}
