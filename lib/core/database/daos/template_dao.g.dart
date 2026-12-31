// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'template_dao.dart';

// ignore_for_file: type=lint
mixin _$TemplateDaoMixin on DatabaseAccessor<AppDatabase> {
  $RoutineTemplatesTable get routineTemplates =>
      attachedDatabase.routineTemplates;
  $ExercisesTable get exercises => attachedDatabase.exercises;
  $TemplateExercisesTable get templateExercises =>
      attachedDatabase.templateExercises;
  $TemplateSetsTable get templateSets => attachedDatabase.templateSets;
  TemplateDaoManager get managers => TemplateDaoManager(this);
}

class TemplateDaoManager {
  final _$TemplateDaoMixin _db;
  TemplateDaoManager(this._db);
  $$RoutineTemplatesTableTableManager get routineTemplates =>
      $$RoutineTemplatesTableTableManager(
          _db.attachedDatabase, _db.routineTemplates);
  $$ExercisesTableTableManager get exercises =>
      $$ExercisesTableTableManager(_db.attachedDatabase, _db.exercises);
  $$TemplateExercisesTableTableManager get templateExercises =>
      $$TemplateExercisesTableTableManager(
          _db.attachedDatabase, _db.templateExercises);
  $$TemplateSetsTableTableManager get templateSets =>
      $$TemplateSetsTableTableManager(_db.attachedDatabase, _db.templateSets);
}
