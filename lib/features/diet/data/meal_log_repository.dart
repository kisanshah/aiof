import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/meal_log_dao.dart';
import '../../../core/enums/enums.dart';

/// Logs what was eaten, one entry at a time.
@lazySingleton
class MealLogRepository {
  MealLogRepository(this._dao, this._uuid);

  final MealLogDao _dao;
  final Uuid _uuid;

  /// The calendar key a [day] is stored under — "YYYY-MM-DD" in local time, so
  /// a day boundary is the user's midnight and not UTC's.
  static String keyFor(DateTime day) {
    final m = day.month.toString().padLeft(2, '0');
    final d = day.day.toString().padLeft(2, '0');
    return '${day.year}-$m-$d';
  }

  Stream<List<MealLogEntry>> watchDay(DateTime day) =>
      _dao.watchDay(keyFor(day));

  Future<List<MealLogEntry>> getDay(DateTime day) => _dao.getDay(keyFor(day));

  /// Logs [servings] of [food]. Macros are multiplied out and stored on the
  /// entry: editing the food later must not rewrite what was already eaten.
  Future<void> logFood({
    required FoodEntry food,
    required double servings,
    required MealType mealType,
    required DateTime day,
  }) {
    return _dao.insertOne(
      MealLogsCompanion.insert(
        id: _uuid.v4(),
        date: keyFor(day),
        mealType: mealType,
        foodId: Value(food.id),
        foodName: food.name,
        servingLabel: food.servingLabel,
        servings: servings,
        calories: food.calories * servings,
        protein: food.protein * servings,
        carbs: food.carbs * servings,
        fat: food.fat * servings,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  /// A calorie-only entry for food you can't look up and can't weigh —
  /// someone else's cooking, a restaurant plate. A roughly-right day is worth
  /// far more than an abandoned one.
  Future<void> logEstimate({
    required String name,
    required double calories,
    required MealType mealType,
    required DateTime day,
    double protein = 0,
    double carbs = 0,
    double fat = 0,
  }) {
    return _dao.insertOne(
      MealLogsCompanion.insert(
        id: _uuid.v4(),
        date: keyFor(day),
        mealType: mealType,
        foodName: name.trim(),
        servingLabel: 'serving',
        servings: 1,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  /// Changes how much of an already-logged item was eaten, rescaling its
  /// macros from the stored per-serving ratio.
  Future<void> updateServings(MealLogEntry entry, double servings) {
    final factor = entry.servings == 0 ? 0.0 : servings / entry.servings;
    return _dao.updateOne(
      entry.copyWith(
        servings: servings,
        calories: entry.calories * factor,
        protein: entry.protein * factor,
        carbs: entry.carbs * factor,
        fat: entry.fat * factor,
      ),
    );
  }

  /// Overwrites an entry's numbers with the user's own.
  ///
  /// The catalog is a table of home-style approximations — someone else's dal
  /// is not yours, and a restaurant's is neither. Correcting one entry is a
  /// snapshot edit and never touches the food it came from.
  Future<void> updateMacros(
    MealLogEntry entry, {
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
  }) {
    return _dao.updateOne(entry.copyWith(
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
    ));
  }

  Future<void> moveToMeal(MealLogEntry entry, MealType mealType) =>
      _dao.updateOne(entry.copyWith(mealType: mealType));

  Future<void> remove(String id) => _dao.deleteOne(id);

  /// Copies every entry from [from] onto [to] — the "same as yesterday"
  /// shortcut, which for most people covers breakfast outright.
  Future<int> copyDay({required DateTime from, required DateTime to}) async {
    final source = await _dao.getDay(keyFor(from));
    if (source.isEmpty) return 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    await _dao.insertAll([
      for (var i = 0; i < source.length; i++)
        MealLogsCompanion.insert(
          id: _uuid.v4(),
          date: keyFor(to),
          mealType: source[i].mealType,
          foodId: Value(source[i].foodId),
          foodName: source[i].foodName,
          servingLabel: source[i].servingLabel,
          servings: source[i].servings,
          calories: source[i].calories,
          protein: source[i].protein,
          carbs: source[i].carbs,
          fat: source[i].fat,
          // Keeps the original ordering stable inside the new day.
          createdAt: now + i,
        ),
    ]);
    return source.length;
  }
}
