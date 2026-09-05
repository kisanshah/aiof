/// Classification of a set within an exercise (PRD 2.2 / 2.3).
enum SetType {
  warmup,
  working,
  dropSet,
  failure;

  String get label => switch (this) {
        SetType.warmup => 'Warm-up',
        SetType.working => 'Working Set',
        SetType.dropSet => 'Drop Set',
        SetType.failure => 'Failure',
      };

  /// Compact badge glyph shown in the set-row leading slot. Working sets show
  /// their ordinal number instead of a letter, so this returns null for them.
  String? get badge => switch (this) {
        SetType.warmup => 'W',
        SetType.working => null,
        SetType.dropSet => 'D',
        SetType.failure => 'F',
      };
}
