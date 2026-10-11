import 'package:aiof/core/di/injection.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/diet/data/diet_repository.dart';
import 'package:aiof/features/diet/data/meal_log_repository.dart';
import 'package:aiof/features/diet/data/water_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Covers the diet tab: goal onboarding, meal logging against that goal, and
/// the water tracker.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  testWidgets('the diet tab asks for a goal on first visit', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.diet);

    expect(find.text('Personalize Nutrition'), findsWidgets);
  });

  testWidgets('skipping onboarding falls back to the standard target',
      (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.diet);

    await tester.tapText('Skip for now (Use standard 2,000 kcal)');

    final goal = await getIt<DietRepository>().getActiveGoal();
    expect(goal, isNotNull);
    expect(goal!.targetCalories, 2000);
  });

  testWidgets('the dashboard renders once a goal exists', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.diet);
    await tester.tapText('Skip for now (Use standard 2,000 kcal)');

    expect(find.text('CALORIES REMAINING'), findsOneWidget);
    expect(find.text('PROTEIN'), findsOneWidget);
    expect(find.text('Hydration'), findsWidgets);
  });

  testWidgets('a logged meal shows up in the day total', (tester) async {
    await bootApp(tester);
    await tester.openTab(Tabs.diet);
    await tester.tapText('Skip for now (Use standard 2,000 kcal)');

    final today = DateTime.now();
    await getIt<MealLogRepository>().logQuickEntry(
      date: today,
      mealType: MealType.lunch,
      name: 'Test plate',
      calories: 600,
      protein: 40,
      carbs: 60,
      fat: 20,
    );
    await tester.pumpAndSettle();

    final logs = await getIt<MealLogRepository>().getLogsForDate(today);
    expect(logs, hasLength(1));
    expect(logs.single.calories, 600);
    expect(logs.single.protein, closeTo(40, 0.01));
    expect(find.text('Test plate'), findsWidgets);
  });

  testWidgets('water intake accumulates and persists', (tester) async {
    await bootApp(tester);
    final water = getIt<WaterRepository>();
    final today = DateTime.now();

    await water.addWater(today, 250);
    await water.addWater(today, 250);

    expect(await water.getWater(today), 500);
  });

  testWidgets('water never goes negative', (tester) async {
    await bootApp(tester);
    final water = getIt<WaterRepository>();
    final today = DateTime.now();

    await water.addWater(today, 250);
    await water.addWater(today, -1000);

    expect(await water.getWater(today), greaterThanOrEqualTo(0));
  });

  testWidgets('the seeded food catalog is available', (tester) async {
    final db = await bootApp(tester);
    final count = await db.foodDao.countAll();

    expect(count, greaterThan(0));
  });
}
