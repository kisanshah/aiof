import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/diet/data/food_repository.dart';
import 'package:aiof/features/diet/data/meal_log_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late MealLogRepository mealRepo;
  late FoodRepository foodRepo;

  setUp(() async {
    final db = await seededTestDb();
    addTearDown(db.close);
    const uuid = Uuid();
    mealRepo = MealLogRepository(db.mealLogDao, uuid);
    foodRepo = FoodRepository(db.foodDao, uuid);
  });

  test('logs staple food into meal slot with accurate scaled macros', () async {
    final today = DateTime.now();
    final pantry = await foodRepo.getPantry();
    final egg = pantry.firstWhere((f) => f.name.contains('Whole Egg'));

    // Log 3 eggs
    final log = await mealRepo.logFood(
      food: egg,
      mealType: MealType.breakfast,
      amount: 3,
      date: today,
    );

    expect(log.mealType, MealType.breakfast);
    expect(log.foodName, egg.name);
    expect(log.amount, 3);
    expect(log.calories, egg.caloriesFor(3));
    expect(log.protein, closeTo(egg.proteinFor(3), 0.1));
    expect(log.isEaten, isTrue);

    final dailyLogs = await mealRepo.getLogsForDate(today);
    expect(dailyLogs.length, 1);
    expect(dailyLogs.first.id, log.id);
  });

  test('logs quick estimate entry and toggles eaten state', () async {
    final today = DateTime.now();

    final log = await mealRepo.logQuickEntry(
      name: 'Restaurant Meal',
      mealType: MealType.dinner,
      calories: 750,
      protein: 42.0,
      carbs: 65.0,
      fat: 28.0,
      date: today,
    );

    expect(log.calories, 750);
    expect(log.protein, 42.0);

    // Toggle eaten
    await mealRepo.toggleEaten(log.id, false);
    var logs = await mealRepo.getLogsForDate(today);
    expect(logs.first.isEaten, isFalse);

    await mealRepo.toggleEaten(log.id, true);
    logs = await mealRepo.getLogsForDate(today);
    expect(logs.first.isEaten, isTrue);

    // Delete log
    await mealRepo.deleteLog(log.id);
    logs = await mealRepo.getLogsForDate(today);
    expect(logs, isEmpty);
  });

  test('copies yesterday meals into today with new IDs', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));

    await mealRepo.logQuickEntry(
      name: 'Oats & Whey',
      mealType: MealType.breakfast,
      calories: 400,
      protein: 35.0,
      carbs: 50.0,
      fat: 6.0,
      date: yesterday,
    );

    await mealRepo.copyYesterday(today);

    final todayLogs = await mealRepo.getLogsForDate(today);
    expect(todayLogs.length, 1);
    expect(todayLogs.first.foodName, 'Oats & Whey');
    expect(todayLogs.first.calories, 400);
  });
}
