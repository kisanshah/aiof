import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/diet_dao.dart';
import '../../../core/enums/enums.dart';
import '../domain/models/diet_goal.dart';

@lazySingleton
class DietRepository {
  DietRepository(this._dao, this._uuid);

  final DietDao _dao;
  final Uuid _uuid;

  /// Reactive stream of the current active diet goal.
  Stream<DietGoal?> watchActiveGoal() {
    return _dao.watchActiveGoal().map((entry) => entry == null ? null : _toDomain(entry));
  }

  /// One-shot fetch of the current active diet goal.
  Future<DietGoal?> getActiveGoal() async {
    final entry = await _dao.getActiveGoal();
    return entry == null ? null : _toDomain(entry);
  }

  /// Persists a diet goal into local storage.
  Future<void> saveGoal(DietGoal goal) async {
    final companion = DietGoalsCompanion.insert(
      id: goal.id,
      goalType: goal.goalType,
      targetCalories: goal.targetCalories,
      proteinGrams: goal.proteinGrams,
      carbsGrams: goal.carbsGrams,
      fatGrams: goal.fatGrams,
      weightKg: Value(goal.weightKg),
      activityLevel: Value(goal.activityLevel),
      gender: Value(goal.gender),
      createdAt: goal.createdAt,
      updatedAt: goal.updatedAt,
      isActive: const Value(true),
    );
    await _dao.saveGoal(companion);
  }

  /// Saves a newly calculated goal.
  Future<DietGoal> saveCalculatedGoal({
    required DietGoalType goalType,
    required int targetCalories,
    required int proteinGrams,
    required int carbsGrams,
    required int fatGrams,
    required double weightKg,
    required ActivityLevel activityLevel,
    required Gender gender,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _uuid.v4();
    final goal = DietGoal(
      id: id,
      goalType: goalType,
      targetCalories: targetCalories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
      weightKg: weightKg,
      activityLevel: activityLevel,
      gender: gender,
      createdAt: now,
      updatedAt: now,
      isActive: true,
    );
    await saveGoal(goal);
    return goal;
  }

  /// Saves a manual goal entered directly by the user.
  Future<DietGoal> saveManualGoal({
    required int targetCalories,
    required int proteinGrams,
    required int carbsGrams,
    required int fatGrams,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = _uuid.v4();
    final goal = DietGoal(
      id: id,
      goalType: DietGoalType.custom,
      targetCalories: targetCalories,
      proteinGrams: proteinGrams,
      carbsGrams: carbsGrams,
      fatGrams: fatGrams,
      createdAt: now,
      updatedAt: now,
      isActive: true,
    );
    await saveGoal(goal);
    return goal;
  }

  /// Saves standard fallback baseline targets.
  Future<DietGoal> saveBaselineGoal() async {
    final id = _uuid.v4();
    final goal = DietGoal.standardBaseline(id: id);
    await saveGoal(goal);
    return goal;
  }

  DietGoal _toDomain(DietGoalEntry entry) {
    return DietGoal(
      id: entry.id,
      goalType: entry.goalType,
      targetCalories: entry.targetCalories,
      proteinGrams: entry.proteinGrams,
      carbsGrams: entry.carbsGrams,
      fatGrams: entry.fatGrams,
      weightKg: entry.weightKg,
      activityLevel: entry.activityLevel,
      gender: entry.gender,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
      isActive: entry.isActive,
    );
  }
}
