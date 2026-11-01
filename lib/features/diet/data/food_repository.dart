import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/food_dao.dart';
import '../../../core/database/daos/meal_log_dao.dart';
import '../../../core/enums/enums.dart';

/// Reads the food catalog and creates user foods.
@lazySingleton
class FoodRepository {
  FoodRepository(this._foodDao, this._mealLogDao, this._uuid);

  final FoodDao _foodDao;
  final MealLogDao _mealLogDao;
  final Uuid _uuid;

  Future<List<FoodEntry>> search(String term) {
    if (term.trim().isEmpty) return Future.value(const []);
    return _foodDao.search(term);
  }

  Future<FoodEntry?> getById(String id) => _foodDao.getById(id);

  /// The foods already logged, most recent first.
  ///
  /// This is what the add sheet opens on, because after a week or so it is
  /// most of what anyone logs — people eat the same twenty-odd things.
  Future<List<FoodEntry>> recentFoods({int limit = 12}) async {
    final recent = await _mealLogDao.recent(limit: limit * 2);
    final foods = <FoodEntry>[];
    for (final entry in recent) {
      final id = entry.foodId;
      if (id == null) continue;
      final food = await _foodDao.getById(id);
      if (food != null) foods.add(food);
      if (foods.length >= limit) break;
    }
    return foods;
  }

  /// Creates a food the catalog doesn't have — the answer for home cooking
  /// that only one household makes.
  Future<FoodEntry> createCustom({
    required String name,
    required FoodCategory category,
    required String servingLabel,
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
    double? servingGrams,
  }) async {
    final id = _uuid.v4();
    await _foodDao.insertOne(
      FoodsCompanion.insert(
        id: id,
        name: name.trim(),
        category: category,
        servingLabel: servingLabel.trim(),
        servingGrams: Value(servingGrams),
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        isCustom: const Value(true),
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    return (await _foodDao.getById(id))!;
  }

  /// Only ever used on custom foods; catalog rows are not the user's to delete.
  Future<void> deleteCustom(String id) => _foodDao.deleteFood(id);
}
