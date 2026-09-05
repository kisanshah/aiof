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

  @override
  Set<Column> get primaryKey => {id};
}

/// A planned set (target reps/weight/type) inside a template exercise.
class TemplateSets extends Table {
  TextColumn get id => text()();
  TextColumn get templateExerciseId =>
      text().references(TemplateExercises, #id, onDelete: KeyAction.cascade)();
  IntColumn get orderIndex => integer()();
  TextColumn get setType => textEnum<SetType>()();
  IntColumn get targetReps => integer().nullable()();
  RealColumn get targetWeight => real().nullable()();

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
  IntColumn get actualReps => integer().nullable()();
  RealColumn get actualWeight => real().nullable()();
  BoolColumn get isCompleted => boolean().withDefault(const Constant(false))();
  IntColumn get completedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
