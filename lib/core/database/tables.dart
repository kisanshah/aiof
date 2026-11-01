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

  @override
  Set<Column> get primaryKey => {id};
}

/// Nutritional target profile and active diet goal (calories and macros). Phase 1.
@DataClassName('DietGoalEntry')
class DietGoals extends Table {
  TextColumn get id => text()();
  TextColumn get goalType => textEnum<DietGoalType>()();
  IntColumn get targetCalories => integer()();
  IntColumn get proteinGrams => integer()();
  IntColumn get carbsGrams => integer()();
  IntColumn get fatGrams => integer()();
  RealColumn get weightKg => real().nullable()();
  TextColumn get activityLevel => textEnum<ActivityLevel>().nullable()();
  TextColumn get gender => textEnum<Gender>().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Master food catalog and user pantry items. Phase 2.
@DataClassName('FoodEntry')
class Foods extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get category => textEnum<FoodCategory>()();
  RealColumn get servingSize => real()();
  TextColumn get servingUnit => text()();
  IntColumn get calories => integer()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();
  RealColumn get fiber => real().nullable()();
  BoolColumn get isInPantry => boolean().withDefault(const Constant(false))();
  BoolColumn get isCustom => boolean().withDefault(const Constant(false))();
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Daily logged food entries assigned to meal slots (Phase 3).
@DataClassName('DailyMealLogEntry')
class DailyMealLogs extends Table {
  TextColumn get id => text()();
  /// Stored as ISO-8601 date string ("YYYY-MM-DD") for fast date queries.
  TextColumn get date => text()();
  TextColumn get mealType => textEnum<MealType>()();
  TextColumn get foodName => text()();
  TextColumn get foodId => text().nullable()();
  RealColumn get amount => real()();
  TextColumn get unit => text()();
  IntColumn get calories => integer()();
  RealColumn get protein => real()();
  RealColumn get carbs => real()();
  RealColumn get fat => real()();
  BoolColumn get isEaten => boolean().withDefault(const Constant(true))();
  IntColumn get loggedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Daily water intake in milliliters (Phase 5).
@DataClassName('WaterLogEntry')
class DailyWaterLogs extends Table {
  TextColumn get date => text()(); // "YYYY-MM-DD"
  IntColumn get amountMl => integer()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {date};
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

  // Feature flags.
  BoolColumn get dietEnabled => boolean().withDefault(const Constant(false))();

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
