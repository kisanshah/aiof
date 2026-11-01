import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/database/seed/food_catalog_importer.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/diet/data/food_repository.dart';
import 'package:aiof/features/diet/data/meal_log_repository.dart';
import 'package:aiof/features/diet/domain/day_totals.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const uuid = Uuid();

  late AppDatabase db;
  late MealLogRepository logs;
  late FoodRepository foods;

  setUp(() async {
    db = newTestDb();
    await FoodCatalogImporter(db.foodDao, db.metaDao).ensureImported();
    logs = MealLogRepository(db.mealLogDao, uuid);
    foods = FoodRepository(db.foodDao, db.mealLogDao, uuid);
  });
  tearDown(() => db.close());

  Future<FoodEntry> food(String name) async =>
      (await db.foodDao.search(name)).firstWhere((f) => f.name == name);

  test('the bundled catalog covers home cooking, not just packaged food',
      () async {
    expect(await db.foodDao.countAll(), greaterThan(100));
    for (final name in ['Chapati', 'Boiled egg', 'Banana', 'Whey protein']) {
      expect((await db.foodDao.search(name)).map((f) => f.name),
          contains(name), reason: '$name missing from the catalog');
    }
    // The case the feature was designed around: unlabelled home-cooked veg.
    final curry = await db.foodDao.search('curry');
    expect(curry.any((f) => f.name.contains('home-style')), isTrue);
  });

  group("a whole day's logging", () {
    test('counts of household servings add up', () async {
      final day = DateTime(2026, 11, 2);

      // 4 boiled eggs, 1 scoop whey with 200 ml milk, 2 bananas,
      // 4 chapati with a katori of veg curry.
      await logs.logFood(
          food: await food('Boiled egg'),
          servings: 4,
          mealType: MealType.breakfast,
          day: day);
      await logs.logFood(
          food: await food('Banana'),
          servings: 2,
          mealType: MealType.breakfast,
          day: day);
      await logs.logFood(
          food: await food('Whey protein'),
          servings: 1,
          mealType: MealType.snack,
          day: day);
      // Milk is catalogued per 100 ml, so 200 ml is two servings.
      await logs.logFood(
          food: await food('Milk, toned'),
          servings: 2,
          mealType: MealType.snack,
          day: day);
      await logs.logFood(
          food: await food('Chapati'),
          servings: 4,
          mealType: MealType.lunch,
          day: day);
      await logs.logFood(
          food: await food('Mixed veg curry (home-style)'),
          servings: 1,
          mealType: MealType.lunch,
          day: day);

      final entries = await logs.getDay(day);
      expect(entries, hasLength(6));

      final totals = DayTotals.of(entries);
      // 312 + 210 + 120 + 96 + 416 + 180
      expect(roundCalories(totals.calories), 1334);
      expect(totals.protein, greaterThan(50));

      final byMeal = groupByMeal(entries);
      expect(byMeal[MealType.breakfast], hasLength(2));
      expect(byMeal[MealType.lunch], hasLength(2));
      expect(byMeal[MealType.snack], hasLength(2));
      expect(byMeal[MealType.dinner], isEmpty);
    });

    test('a day is scoped to its own date', () async {
      final day = DateTime(2026, 11, 2);
      await logs.logFood(
          food: await food('Banana'),
          servings: 1,
          mealType: MealType.snack,
          day: day);
      expect(await logs.getDay(day.add(const Duration(days: 1))), isEmpty);
    });
  });

  test('editing servings rescales the macros', () async {
    final day = DateTime(2026, 11, 2);
    await logs.logFood(
        food: await food('Chapati'),
        servings: 4,
        mealType: MealType.lunch,
        day: day);

    final entry = (await logs.getDay(day)).single;
    await logs.updateServings(entry, 2);

    final updated = (await logs.getDay(day)).single;
    expect(updated.servings, 2);
    expect(updated.calories, closeTo(entry.calories / 2, 0.01));
    expect(updated.protein, closeTo(entry.protein / 2, 0.01));
  });

  test('a logged entry survives its food being deleted', () async {
    final day = DateTime(2026, 11, 2);
    final custom = await foods.createCustom(
      name: "Mum's rajma",
      category: FoodCategory.protein,
      servingLabel: 'katori',
      calories: 210,
      protein: 9,
      carbs: 28,
      fat: 7,
    );
    await logs.logFood(
        food: custom, servings: 2, mealType: MealType.dinner, day: day);

    await foods.deleteCustom(custom.id);

    // The snapshot rule: history is not the catalog's to rewrite.
    final entry = (await logs.getDay(day)).single;
    expect(entry.foodName, "Mum's rajma");
    expect(entry.calories, 420);
    expect(await db.foodDao.getById(custom.id), isNull);
  });

  test('copying yesterday reproduces the day', () async {
    final yesterday = DateTime(2026, 11, 1);
    final today = DateTime(2026, 11, 2);
    await logs.logFood(
        food: await food('Chapati'),
        servings: 4,
        mealType: MealType.lunch,
        day: yesterday);
    await logs.logFood(
        food: await food('Boiled egg'),
        servings: 2,
        mealType: MealType.breakfast,
        day: yesterday);

    expect(await logs.copyDay(from: yesterday, to: today), 2);

    final copied = await logs.getDay(today);
    expect(copied.map((e) => e.foodName), ['Chapati', 'Boiled egg']);
    expect(await logs.getDay(yesterday), hasLength(2));
  });

  test('an estimate logs without a catalog food behind it', () async {
    final day = DateTime(2026, 11, 2);
    await logs.logEstimate(
        name: 'Restaurant thali',
        calories: 800,
        mealType: MealType.dinner,
        day: day);

    final entry = (await logs.getDay(day)).single;
    expect(entry.foodId, isNull);
    expect(entry.calories, 800);
  });

  test('recents surface what was actually logged', () async {
    final day = DateTime(2026, 11, 2);
    await logs.logFood(
        food: await food('Chapati'),
        servings: 4,
        mealType: MealType.lunch,
        day: day);
    await logs.logFood(
        food: await food('Banana'),
        servings: 1,
        mealType: MealType.snack,
        day: day);

    final recent = await foods.recentFoods();
    expect(recent.map((f) => f.name), containsAll(['Chapati', 'Banana']));
  });

  group('DayTotals', () {
    test('progress clamps but remaining goes negative', () {
      const totals = DayTotals(calories: 3400);
      expect(totals.progressToward(3000), 1.0);
      expect(totals.remainingOf(3000), -400);
    });

    test('an empty day reports nothing eaten', () {
      expect(DayTotals.of(const []).isEmpty, isTrue);
    });
  });
}
