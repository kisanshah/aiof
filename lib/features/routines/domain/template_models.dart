import '../../../core/database/app_database.dart';
import '../../../core/enums/enums.dart';

/// A mutable planned set inside the routine builder.
class TemplateSetDraft {
  TemplateSetDraft({
    required this.id,
    this.setType = SetType.working,
    this.targetReps,
    this.targetWeight,
    this.targetSeconds,
  });

  final String id;
  SetType setType;
  int? targetReps;
  double? targetWeight;

  /// Target duration in seconds, for timed exercises.
  int? targetSeconds;
}

/// A mutable exercise slot inside the routine builder, carrying its master
/// [exercise] (for name/muscle/equipment) and its ordered planned sets.
class TemplateExerciseDraft {
  TemplateExerciseDraft({
    required this.id,
    required this.exercise,
    this.tracking = TrackingType.weightReps,
    this.notes,
    List<TemplateSetDraft>? sets,
  }) : sets = sets ?? [];

  final String id;
  final Exercise exercise;

  /// How this exercise's sets are measured.
  TrackingType tracking;
  String? notes;
  List<TemplateSetDraft> sets;
}

/// The in-memory working copy of a routine template edited by the builder.
/// Persisted transactionally on save; never touches the DB until then.
class TemplateDraft {
  TemplateDraft({
    required this.id,
    this.title = '',
    Set<int>? suggestedDays,
    this.notes,
    List<TemplateExerciseDraft>? exercises,
    this.isNew = true,
    this.sortOrder = 0,
    this.createdAt,
  })  : suggestedDays = suggestedDays ?? <int>{},
        exercises = exercises ?? <TemplateExerciseDraft>[];

  final String id;
  String title;
  Set<int> suggestedDays;
  String? notes;
  List<TemplateExerciseDraft> exercises;
  bool isNew;
  int sortOrder;
  int? createdAt;

  int get totalSets =>
      exercises.fold(0, (sum, e) => sum + e.sets.length);
}
