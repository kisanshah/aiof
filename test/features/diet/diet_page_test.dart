import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/database/seed/food_catalog_importer.dart';
import 'package:aiof/core/di/injection.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/body/data/body_repository.dart';
import 'package:aiof/features/diet/data/diet_goal_repository.dart';
import 'package:aiof/features/diet/data/meal_log_repository.dart';
import 'package:aiof/features/diet/presentation/cubit/daily_diet_cubit.dart';
import 'package:aiof/features/diet/presentation/cubit/diet_goal_cubit.dart';
import 'package:aiof/features/diet/presentation/pages/diet_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

/// Pumps a few frames rather than settling.
///
/// The page shows a progress indicator until the goal stream has delivered,
/// and `pumpAndSettle` waits on an animation that never ends — the same trap
/// the live-workout stopwatch sets.
Future<void> _settleOnce(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Tears the page down and lets drift's cleanup run.
///
/// Cancelling a drift query stream schedules a zero-duration timer, and the
/// test harness fails any test that finishes with one still pending — so the
/// tree has to come down and be pumped once inside the test body.
Future<void> _disposePage(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  // A bare pump() advances the fake clock by zero, so drift's zero-duration
  // cleanup timer would still be pending when the test ends.
  await tester.pump(const Duration(milliseconds: 1));
  await tester.pump(const Duration(milliseconds: 1));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const uuid = Uuid();

  late AppDatabase db;
  late DietGoalRepository goals;
  late MealLogRepository logs;

  setUp(() async {
    db = newTestDb();
    await FoodCatalogImporter(db.foodDao, db.metaDao).ensureImported();
    goals = DietGoalRepository(db.dietDao, uuid);
    logs = MealLogRepository(db.mealLogDao, uuid);
    getIt
      ..registerFactory<DietGoalCubit>(
          () => DietGoalCubit(goals, BodyRepository(db.bodyDao, uuid)))
      ..registerFactory<DailyDietCubit>(() => DailyDietCubit(logs));
  });
  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  Future<void> saveGoal() => goals.save(
        direction: GoalDirection.gain,
        maintenanceCalories: 2800,
        targetCalories: 3000,
        activity: ActivityLevel.moderate,
        weightKg: 72,
        heightCm: 175,
        age: 28,
        gender: Gender.male,
      );

  testWidgets('with no goal it offers a button, not a form', (tester) async {
    await tester.pumpWidget(testHarness(const DietPage()));
    await _settleOnce(tester);

    expect(find.text('Set your goal'), findsOneWidget);
    // The form belongs in a sheet — a first-timer should not land on inputs.
    expect(find.byType(TextField), findsNothing);
    await _disposePage(tester);
  });

  testWidgets('with a goal it shows the day against the target',
      (tester) async {
    await saveGoal();
    final day = DateTime.now();
    final chapati =
        (await db.foodDao.search('Chapati')).firstWhere((f) => f.name == 'Chapati');
    await logs.logFood(
        food: chapati, servings: 4, mealType: MealType.lunch, day: day);

    await tester.pumpWidget(testHarness(const DietPage()));
    await _settleOnce(tester);

    expect(find.text('Set your goal'), findsNothing);
    expect(find.text('Today'), findsOneWidget);
    // 104 kcal × 4 servings, against the 3,000 target.
    expect(find.text('416'), findsWidgets);
    expect(find.text('/ 3000 kcal'), findsOneWidget);
    expect(find.text('LUNCH'), findsOneWidget);
    expect(find.text('Chapati'), findsOneWidget);
    expect(find.text('4 pieces'), findsOneWidget);
    await _disposePage(tester);
  });

  testWidgets('an empty day offers to copy yesterday', (tester) async {
    await saveGoal();
    await tester.pumpWidget(testHarness(const DietPage()));
    await _settleOnce(tester);

    expect(find.text('Nothing logged yet'), findsOneWidget);
    expect(find.text('Same as yesterday'), findsOneWidget);
    await _disposePage(tester);
  });

  testWidgets('the day view lays out without overflowing', (tester) async {
    await saveGoal();
    final day = DateTime.now();
    for (final name in ['Chapati', 'Banana', 'Boiled egg']) {
      final food =
          (await db.foodDao.search(name)).firstWhere((f) => f.name == name);
      await logs.logFood(
          food: food, servings: 4, mealType: MealType.lunch, day: day);
    }

    await tester.pumpWidget(testHarness(const DietPage()));
    await _settleOnce(tester);

    // A RenderFlex overflow reports itself through the error reporter, which
    // the harness turns into a test failure — so reaching here is the check.
    expect(tester.takeException(), isNull);
    await _disposePage(tester);
  });
}
