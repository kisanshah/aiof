import 'package:drift/drift.dart';

import '../enums/enums.dart';
import 'converters.dart';

/// Master exercise catalog (seeded library + user-created custom exercises).
class Exercises extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get primaryMuscle => textEnum<Muscle>()();
  TextColumn get secondaryMuscles => text().map(const MuscleListConverter())();
  TextColumn get category => textEnum<MuscleCategory>()();
  TextColumn get equipment => textEnum<Equipment>()();
  TextColumn get prepInstructions => text().withDefault(const Constant(''))();
  TextColumn get executionSteps => text().map(const StringListConverter())();
  TextColumn get formTips => text().map(const StringListConverter())();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  /// How this exercise is measured — fixed by the exercise itself (weight+reps
  /// for weighted lifts, reps-only for bodyweight, timed for holds like planks).
  TextColumn get tracking =>
      textEnum<TrackingType>().withDefault(const Constant('weightReps'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A reusable routine plan (calendar-free template). PRD 2.2.
class RoutineTemplates extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  TextColumn get suggestedDays => text().map(const IntListConverter())();
  TextColumn get notes => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// An exercise slotted into a routine template.
class TemplateExercises extends Table {
  TextColumn get id => text()();
  TextColumn get templateId =>
      text().references(RoutineTemplates, #id, onDelete: KeyAction.cascade)();
  TextColumn get exerciseId => text().references(Exercises, #id)();
  IntColumn get orderIndex => integer()();
  TextColumn get notes => text().nullable()();

  /// How this exercise's sets are measured (weight+reps / reps-only / timed).
  TextColumn get tracking =>
      textEnum<TrackingType>().withDefault(const Constant('weightReps'))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A planned set (target reps/weight/time/type) inside a template exercise.
class TemplateSets extends Table {
  TextColumn get id => text()();
  TextColumn get templateExerciseId =>
      text().references(TemplateExercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderIndex => integer()();
  TextColumn get setType => textEnum<SetType>()();
  IntColumn get targetReps => integer().nullable()();
  RealColumn get targetWeight => real().nullable()();

  /// Target duration in seconds, for timed exercises.
  IntColumn get targetSeconds => integer().nullable()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A live/completed workout session. Immutable snapshot cloned from a template
/// (or a blank Quick Start). PRD 2.3 — Phase 3.
class WorkoutSessions extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();

  /// Soft reference to the source template (nullable, NO foreign key) so that
  /// editing/deleting the template never mutates this frozen session.
  TextColumn get templateId => text().nullable()();
  TextColumn get status => textEnum<SessionStatus>()();
  IntColumn get startedAt => integer()();
  IntColumn get completedAt => integer().nullable()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Frozen snapshot of an exercise within a session (identity copied in).
class SessionExercises extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId =>
      text().references(WorkoutSessions, #id, onDelete: KeyAction.cascade)();

  /// Soft reference to the master exercise (for history/analytics). No FK so a
  /// later deletion of the master exercise cannot corrupt this snapshot.
  TextColumn get sourceExerciseId => text().nullable()();
  TextColumn get name => text()();
  TextColumn get primaryMuscle => textEnum<Muscle>()();
  TextColumn get secondaryMuscles => text().map(const MuscleListConverter())();
  TextColumn get equipment => textEnum<Equipment>()();
  IntColumn get orderIndex => integer()();

  /// How this exercise's sets are measured (weight+reps / reps-only / timed).
  TextColumn get tracking =>
      textEnum<TrackingType>().withDefault(const Constant('weightReps'))();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// A logged set inside a session exercise. Target values act as ghost-text;
/// actual values are committed on completion. PRD 2.3.B.
class SessionSets extends Table {
  TextColumn get id => text()();
  TextColumn get sessionExerciseId =>
      text().references(SessionExercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderIndex => integer()();
  TextColumn get setType => textEnum<SetType>()();
  IntColumn get targetReps => integer().nullable()();
  RealColumn get targetWeight => real().nullable()();
  IntColumn get targetSeconds => integer().nullable()();
  IntColumn get actualReps => integer().nullable()();
  RealColumn get actualWeight => real().nullable()();
  IntColumn get actualSeconds => integer().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get completedAt => integer().nullable()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}


/// Single-row table (id is always [UserSettingsEntry.singletonId]) holding every
/// app preference and the lightweight user profile. One row keeps reads cheap
/// and makes "reset to defaults" a single write.
@DataClassName('UserSettingsEntry')
class UserSettings extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();

  // Appearance.
  TextColumn get themeMode => textEnum<AppThemeMode>()();
  TextColumn get unitSystem => textEnum<UnitSystem>()();

  // Workout defaults.
  IntColumn get restTimerSeconds => integer().withDefault(const Constant(90))();
  BoolColumn get autoStartRestTimer =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get hapticsEnabled => boolean().withDefault(const Constant(true))();
  IntColumn get weeklyWorkoutGoal => integer().withDefault(const Constant(4))();

  // Notifications.
  BoolColumn get notificationsEnabled =>
      boolean().withDefault(const Constant(true))();
  BoolColumn get restTimerAlertEnabled =>
      boolean().withDefault(const Constant(true))();


  // Profile.
  TextColumn get displayName => text().nullable()();
  RealColumn get heightCm => real().nullable()();
  IntColumn get birthYear => integer().nullable()();
  TextColumn get gender => textEnum<Gender>().nullable()();

  IntColumn get updatedAt => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A point-in-time body measurement. Values are always metric (kg / cm / %);
/// the display layer converts per the active [UnitSystem].
@DataClassName('BodyMeasurementEntry')
class BodyMeasurements extends Table {
  TextColumn get id => text()();
  TextColumn get type => textEnum<MeasurementType>()();
  RealColumn get value => real()();
  TextColumn get note => text().nullable()();

  /// Epoch ms of the *day* being recorded (local midnight), so a day can hold
  /// at most one entry per type and charts bucket cleanly.
  IntColumn get measuredAt => integer()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Small key/value store for things the app records about itself rather than
/// about the user — currently which version of the imported exercise catalog
/// is already in the database, so first-launch import happens exactly once and
/// a newer catalog (bundled or fetched) can be detected later.
class AppMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Master food catalog — the bundled curated list plus anything the user
/// creates.
///
/// Foods are measured in real units only: a countable `piece`, or `g` / `ml`
/// per 100. Vessels like "bowl" were tried and dropped — two households differ
/// by half again, so the numbers could not be compared or carried forward.
@DataClassName('FoodEntry')
class Foods extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Set for packaged items ("Optimum Nutrition"); null for generic foods.
  TextColumn get brand => text().nullable()();
  TextColumn get category => textEnum<FoodCategory>()();

  /// The unit this food is measured in: "piece", "g" or "ml".
  TextColumn get servingLabel => text()();

  /// Grams (or millilitres) in one serving — 100 for weighed and poured
  /// foods, the piece's own weight for countable ones.
  RealColumn get servingGrams => real().nullable()();

  /// Macros for exactly one serving.
  RealColumn get calories => real()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();
  RealColumn get fiber => real().nullable()();

  /// A named portion this food is normally taken in — the scoop in the tub, a
  /// teaspoon, a 250 ml glass. Exact, product- or convention-defined measures,
  /// unlike the bowls this catalog once used as its unit. They are a shortcut
  /// to the right number of grams, never the stored amount.
  TextColumn get portionLabel => text().nullable()();
  RealColumn get portionGrams => real().nullable()();

  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The active calorie and macro target. Maintenance is stored alongside the
/// target so the Today screen can say "+200 over maintenance" rather than just
/// showing a number with no context.
@DataClassName('DietGoalEntry')
class DietGoals extends Table {
  TextColumn get id => text()();
  TextColumn get direction => textEnum<GoalDirection>()();

  /// Calculated maintenance (TDEE) at the time the goal was set.
  IntColumn get maintenanceCalories => integer()();

  /// What the user actually committed to — never silently derived.
  IntColumn get targetCalories => integer()();
  IntColumn get proteinGrams => integer()();
  IntColumn get carbsGrams => integer()();
  IntColumn get fatGrams => integer()();

  /// The inputs the maintenance figure came from, kept so the goal can be
  /// re-opened and adjusted without re-asking for everything.
  TextColumn get activityLevel => textEnum<ActivityLevel>()();
  RealColumn get weightKg => real()();
  RealColumn get heightCm => real()();
  IntColumn get age => integer()();
  TextColumn get gender => textEnum<Gender>()();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// One logged item on one day.
///
/// Follows the same immutable-snapshot rule as `session_exercises`: the food's
/// name, serving label and macros are copied in and [foodId] is a soft
/// reference with NO foreign key, so editing or deleting a food never rewrites
/// what was already eaten.
@DataClassName('MealLogEntry')
class MealLogs extends Table {
  TextColumn get id => text()();

  /// ISO-8601 calendar date ("YYYY-MM-DD"). The whole feature queries by day,
  /// so this stays a cheap string comparison rather than a timestamp range.
  TextColumn get date => text()();
  TextColumn get mealType => textEnum<MealType>()();

  TextColumn get foodId => text().nullable()();
  TextColumn get foodName => text()();
  TextColumn get servingLabel => text()();

  /// Servings eaten. Fractional: 1.5 of a 100 g food is 150 g, and half a
  /// chapati is 0.5.
  RealColumn get servings => real()();

  /// Macros for this entry as logged (serving macros × [servings]).
  RealColumn get calories => real()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();

  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer().withDefault(const Constant(0))();
  IntColumn get deletedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Outbox queue of locally mutated rows waiting to be pushed to Supabase.
/// Composite primary key deduplicates repeated edits to the same row.
@DataClassName('SyncOutboxEntry')
class SyncOutbox extends Table {
  TextColumn get entityTable => text()();
  TextColumn get rowId => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {entityTable, rowId};
}
