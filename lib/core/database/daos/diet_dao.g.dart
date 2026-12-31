// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'diet_dao.dart';

// ignore_for_file: type=lint
mixin _$DietDaoMixin on DatabaseAccessor<AppDatabase> {
  $DietGoalsTable get dietGoals => attachedDatabase.dietGoals;
  DietDaoManager get managers => DietDaoManager(this);
}

class DietDaoManager {
  final _$DietDaoMixin _db;
  DietDaoManager(this._db);
  $$DietGoalsTableTableManager get dietGoals =>
      $$DietGoalsTableTableManager(_db.attachedDatabase, _db.dietGoals);
}
