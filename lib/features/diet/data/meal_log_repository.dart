import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/meal_log_dao.dart';
import '../../../core/enums/enums.dart';
import '../domain/models/food.dart';
import '../domain/models/meal_log.dart';
import '../domain/models/weekly_adherence.dart';

@lazySingleton
class MealLogRepository {
  MealLogRepository(this._dao, this._uuid);

  final MealLogDao _dao;
  final Uuid _uuid;

  static String formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  /// Reactive stream of logs for a given calendar date.
  Stream<List<MealLog>> watchLogsForDate(DateTime date) {
    final dateStr = formatDate(date);
    return _dao.watchLogsForDate(dateStr).map((entries) => entries.map(_toDomain).toList());
  }

  /// One-shot fetch of logs for a calendar date.
  Future<List<MealLog>> getLogsForDate(DateTime date) async {
    final dateStr = formatDate(date);
    final entries = await _dao.getLogsForDate(dateStr);
    return entries.map(_toDomain).toList();
  }

  /// Logs a food from the pantry/catalog into a specific meal slot.
  Future<MealLog> logFood({
    required Food food,
    required MealType mealType,
    required double amount,
    required DateTime date,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    final dateStr = formatDate(date);

    final calories = food.caloriesFor(amount);
    final protein = food.proteinFor(amount);
    final carbs = food.carbsFor(amount);
    final fat = food.fatFor(amount);

    final companion = DailyMealLogsCompanion.insert(
      id: id,
      date: dateStr,
      mealType: mealType,
      foodName: food.name,
      foodId: Value(food.id),
      amount: amount,
      unit: food.servingUnit,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      isEaten: const Value(true),
      loggedAt: now,
    );

    await _dao.insertLog(companion);

    return MealLog(
      id: id,
      date: dateStr,
      mealType: mealType,
      foodName: food.name,
      foodId: food.id,
      amount: amount,
      unit: food.servingUnit,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      isEaten: true,
      loggedAt: now,
    );
  }

  /// Logs an ad-hoc or quick-estimated meal (e.g. restaurant dining).
  Future<MealLog> logQuickEntry({
    required String name,
    required MealType mealType,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
    required DateTime date,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    final dateStr = formatDate(date);

    final companion = DailyMealLogsCompanion.insert(
      id: id,
      date: dateStr,
      mealType: mealType,
      foodName: name.trim(),
      amount: 1,
      unit: 'portion',
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      isEaten: const Value(true),
      loggedAt: now,
    );

    await _dao.insertLog(companion);

    return MealLog(
      id: id,
      date: dateStr,
      mealType: mealType,
      foodName: name.trim(),
      amount: 1,
      unit: 'portion',
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      isEaten: true,
      loggedAt: now,
    );
  }

  /// Toggles the eaten state of a logged item.
  Future<void> toggleEaten(String id, bool isEaten) => _dao.toggleEaten(id, isEaten);

  /// Deletes a logged item.
  Future<int> deleteLog(String id) => _dao.deleteLog(id);

  /// Clears an entire meal slot on a specific date.
  Future<int> clearMeal(DateTime date, MealType mealType) {
    return _dao.clearMeal(formatDate(date), mealType);
  }

  /// Copies all meals from yesterday into today.
  Future<void> copyYesterday(DateTime today) {
    final yesterday = today.subtract(const Duration(days: 1));
    return _dao.copyDay(
      fromDate: formatDate(yesterday),
      toDate: formatDate(today),
      newIdGenerator: () => _uuid.v4(),
    );
  }

  /// Fetches a 7-day adherence window ending on [referenceDate] (trailing 7 days).
  Future<WeeklyAdherence> getWeeklyAdherence({
    required DateTime referenceDate,
    required int targetCalories,
    required int targetProtein,
  }) async {
    final List<DayAdherence> days = [];
    int totalLoggedCalories = 0;
    double totalLoggedProtein = 0;
    int loggedDayCount = 0;
    int streak = 0;

    for (int i = 6; i >= 0; i--) {
      final dayDate = referenceDate.subtract(Duration(days: i));
      final logs = await getLogsForDate(dayDate);
      final eatenLogs = logs.where((l) => l.isEaten).toList();

      final dayCalories = eatenLogs.fold(0, (sum, l) => sum + l.calories);
      final dayProtein = eatenLogs.fold(0.0, (sum, l) => sum + l.protein);
      final isLogged = eatenLogs.isNotEmpty;

      final isTargetMet = isLogged &&
          (dayCalories - targetCalories).abs() <= 150 &&
          dayProtein >= (targetProtein * 0.80);

      days.add(
        DayAdherence(
          date: dayDate,
          dayLabel: DateFormat('E').format(dayDate),
          calories: dayCalories,
          protein: dayProtein,
          isLogged: isLogged,
          isTargetMet: isTargetMet,
        ),
      );

      if (isLogged) {
        totalLoggedCalories += dayCalories;
        totalLoggedProtein += dayProtein;
        loggedDayCount++;
      }
    }

    for (final day in days.reversed) {
      if (day.isTargetMet) {
        streak++;
      } else if (day.isLogged) {
        break;
      }
    }

    final avgCal = loggedDayCount > 0 ? (totalLoggedCalories / loggedDayCount).round() : 0;
    final avgProtein = loggedDayCount > 0 ? (totalLoggedProtein / loggedDayCount) : 0.0;

    return WeeklyAdherence(
      days: days,
      targetCalories: targetCalories,
      targetProtein: targetProtein,
      averageCalories: avgCal,
      averageProtein: avgProtein,
      streakDays: streak,
    );
  }

  MealLog _toDomain(DailyMealLogEntry entry) {
    return MealLog(
      id: entry.id,
      date: entry.date,
      mealType: entry.mealType,
      foodName: entry.foodName,
      foodId: entry.foodId,
      amount: entry.amount,
      unit: entry.unit,
      calories: entry.calories,
      protein: entry.protein,
      carbs: entry.carbs,
      fat: entry.fat,
      isEaten: entry.isEaten,
      loggedAt: entry.loggedAt,
    );
  }
}
