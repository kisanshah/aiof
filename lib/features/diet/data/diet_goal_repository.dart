import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/diet_dao.dart';
import '../../../core/enums/enums.dart';
import '../domain/services/calorie_calculator.dart';

/// Stores the calorie and macro target.
@lazySingleton
class DietGoalRepository {
  DietGoalRepository(this._dao, this._uuid);

  final DietDao _dao;
  final Uuid _uuid;

  Stream<DietGoalEntry?> watchActive() => _dao.watchActiveGoal();

  Future<DietGoalEntry?> getActive() => _dao.getActiveGoal();

  /// Saves the goal the user committed to.
  ///
  /// [targetCalories] is passed in rather than derived: the calculator only
  /// ever suggests, and someone who knows they grow on 3,000 should not be
  /// argued down to 3,100 by a formula.
  Future<void> save({
    required GoalDirection direction,
    required int maintenanceCalories,
    required int targetCalories,
    required ActivityLevel activity,
    required double weightKg,
    required double heightCm,
    required int age,
    required Gender gender,
    MacroSplit? macros,
  }) async {
    final split = macros ??
        CalorieCalculator.macros(
            targetCalories: targetCalories, weightKg: weightKg);
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = await _dao.getActiveGoal();

    await _dao.saveGoal(
      DietGoalsCompanion.insert(
        id: existing?.id ?? _uuid.v4(),
        direction: direction,
        maintenanceCalories: maintenanceCalories,
        targetCalories: targetCalories,
        proteinGrams: split.protein,
        carbsGrams: split.carbs,
        fatGrams: split.fat,
        activityLevel: activity,
        weightKg: weightKg,
        heightCm: heightCm,
        age: age,
        gender: gender,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
        isActive: const Value(true),
      ),
    );
  }
}
