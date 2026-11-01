import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/diet/domain/services/calorie_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('bmr', () {
    test('matches Mifflin-St Jeor for a man', () {
      // 10(72) + 6.25(175) - 5(28) + 5 = 1678.75
      expect(
        CalorieCalculator.bmr(
            weightKg: 72, heightCm: 175, age: 28, gender: Gender.male),
        closeTo(1678.75, 0.01),
      );
    });

    test('matches Mifflin-St Jeor for a woman', () {
      // 10(60) + 6.25(165) - 5(30) - 161 = 1320.25
      expect(
        CalorieCalculator.bmr(
            weightKg: 60, heightCm: 165, age: 30, gender: Gender.female),
        closeTo(1320.25, 0.01),
      );
    });
  });

  group('maintenance', () {
    test('scales BMR by activity and rounds to the nearest 10', () {
      final value = CalorieCalculator.maintenance(
        weightKg: 72,
        heightCm: 175,
        age: 28,
        gender: Gender.male,
        activity: ActivityLevel.moderate,
      );
      // 1678.75 * 1.55 = 2602.06 → 2600
      expect(value, 2600);
      expect(value % 10, 0, reason: 'implied precision must stay coarse');
    });

    test('rises with activity', () {
      int at(ActivityLevel level) => CalorieCalculator.maintenance(
            weightKg: 72,
            heightCm: 175,
            age: 28,
            gender: Gender.male,
            activity: level,
          );
      expect(at(ActivityLevel.sedentary), lessThan(at(ActivityLevel.moderate)));
      expect(at(ActivityLevel.moderate), lessThan(at(ActivityLevel.veryActive)));
    });
  });

  group('suggestedTarget', () {
    test('offsets maintenance by direction', () {
      expect(CalorieCalculator.suggestedTarget(2800, GoalDirection.gain), 3100);
      expect(CalorieCalculator.suggestedTarget(2800, GoalDirection.lose), 2400);
      expect(
          CalorieCalculator.suggestedTarget(2800, GoalDirection.maintain), 2800);
    });

    test('never suggests a starvation target', () {
      expect(CalorieCalculator.suggestedTarget(1300, GoalDirection.lose), 1200);
    });
  });

  group('macros', () {
    test('sets protein from bodyweight, not a share of calories', () {
      final cutting =
          CalorieCalculator.macros(targetCalories: 1800, weightKg: 72);
      final bulking =
          CalorieCalculator.macros(targetCalories: 3000, weightKg: 72);
      // The whole point of per-kg protein: it does not fall when calories do.
      expect(cutting.protein, bulking.protein);
      expect(cutting.protein, 130); // 72 * 1.8
    });

    test('the split adds back up to roughly the target', () {
      final split =
          CalorieCalculator.macros(targetCalories: 3000, weightKg: 72);
      expect(split.calories, closeTo(3000, 10));
      expect(split.fat, 83); // 3000 * 0.25 / 9
      expect(split.carbs, greaterThan(0));
    });

    test('carbs floor at zero rather than going negative', () {
      // A heavy user on an unrealistically low target: protein (270 g = 1080
      // kcal) and fat (33 g = 297 kcal) already overrun the 1200 on their own.
      final split =
          CalorieCalculator.macros(targetCalories: 1200, weightKg: 150);
      expect(split.protein, 270);
      expect(split.carbs, 0);
    });
  });
}
