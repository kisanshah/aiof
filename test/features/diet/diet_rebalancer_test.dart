import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/diet/data/meal_log_repository.dart';
import 'package:aiof/features/diet/domain/services/diet_rebalancer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  group('DietRebalancer', () {
    const rebalancer = DietRebalancer();

    test('rebalances dinner budget smoothly when lunch is heavy', () {
      final result = rebalancer.calculate(
        targetCalories: 2200,
        targetProtein: 160,
        consumedCalories: 1500, // 700 kcal consumed earlier
        consumedProtein: 80.0,
        completedMealTypes: {MealType.breakfast, MealType.lunch},
      );

      expect(result.isOverTarget, isFalse);
      expect(result.remainingCalories, 700);
      expect(result.remainingProtein, 80.0);
      expect(result.nextMealType, MealType.snack);
      expect(result.recommendedNextMealCalories, greaterThan(0));
      expect(result.coachingTip, contains('budget auto-adjusted'));
    });

    test('flags over-target with guilt-free recovery tip', () {
      final result = rebalancer.calculate(
        targetCalories: 2000,
        targetProtein: 150,
        consumedCalories: 2150,
        consumedProtein: 130.0,
        completedMealTypes: {MealType.breakfast, MealType.lunch},
      );

      expect(result.isOverTarget, isTrue);
      expect(result.remainingCalories, -150);
      expect(result.coachingTip, contains('reached today’s calorie target'));
    });
  });

  group('WeeklyAdherence in MealLogRepository', () {
    late MealLogRepository mealRepo;

    setUp(() async {
      final db = await seededTestDb();
      addTearDown(db.close);
      mealRepo = MealLogRepository(db.mealLogDao, const Uuid());
    });

    test('calculates 7-day adherence and calorie banking balance', () async {
      final now = DateTime.now();

      // Log 2 days on target
      await mealRepo.logQuickEntry(
        name: 'Day 1 Meals',
        mealType: MealType.lunch,
        calories: 2050,
        protein: 155.0,
        carbs: 200.0,
        fat: 60.0,
        date: now.subtract(const Duration(days: 1)),
      );

      await mealRepo.logQuickEntry(
        name: 'Day 2 Meals',
        mealType: MealType.lunch,
        calories: 1980,
        protein: 150.0,
        carbs: 190.0,
        fat: 58.0,
        date: now,
      );

      final adherence = await mealRepo.getWeeklyAdherence(
        referenceDate: now,
        targetCalories: 2000,
        targetProtein: 150,
      );

      expect(adherence.days.length, 7);
      expect(adherence.streakDays, greaterThanOrEqualTo(2));
      expect(adherence.averageCalories, closeTo(2015, 5));
      expect(adherence.complianceRate, greaterThan(0.8));
    });
  });
}
