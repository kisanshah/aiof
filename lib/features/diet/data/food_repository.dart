import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/food_dao.dart';
import '../../../core/enums/enums.dart';
import '../domain/models/food.dart';

@lazySingleton
class FoodRepository {
  FoodRepository(this._dao, this._uuid);

  final FoodDao _dao;
  final Uuid _uuid;

  /// Reactive stream of user's pantry items.
  Stream<List<Food>> watchPantry() {
    return _dao.watchPantry().map((entries) => entries.map(_toDomain).toList());
  }

  /// Reactive stream of entire food catalog.
  Stream<List<Food>> watchAll() {
    return _dao.watchAll().map((entries) => entries.map(_toDomain).toList());
  }

  /// One-shot fetch of all pantry foods.
  Future<List<Food>> getPantry() async {
    final entries = await _dao.getPantry();
    return entries.map(_toDomain).toList();
  }

  /// One-shot fetch of entire catalog.
  Future<List<Food>> getAll() async {
    final entries = await _dao.getAll();
    return entries.map(_toDomain).toList();
  }

  /// Toggles whether a food item is part of the user's pantry.
  Future<void> togglePantry(String id, bool inPantry) {
    return _dao.togglePantry(id, inPantry);
  }

  /// Updates all pantry items in one transaction.
  Future<void> bulkUpdatePantry(List<String> inPantryIds) {
    return _dao.updatePantryBatch(inPantryIds);
  }

  /// Creates and saves a new custom food item or home recipe.
  Future<Food> createCustomFood({
    required String name,
    required FoodCategory category,
    required double servingSize,
    required String servingUnit,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
    double? fiber,
    bool inPantry = true,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;

    final companion = FoodsCompanion.insert(
      id: id,
      name: name.trim(),
      category: category,
      servingSize: servingSize,
      servingUnit: servingUnit.trim(),
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: Value(fiber),
      isInPantry: Value(inPantry),
      isCustom: const Value(true),
      createdAt: now,
    );

    await _dao.insertOne(companion);

    return Food(
      id: id,
      name: name.trim(),
      category: category,
      servingSize: servingSize,
      servingUnit: servingUnit.trim(),
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: fiber,
      isInPantry: inPantry,
      isCustom: true,
      createdAt: now,
    );
  }

  /// Deletes a custom-created food.
  Future<void> deleteCustomFood(String id) async {
    await _dao.deleteCustom(id);
  }

  Food _toDomain(FoodEntry entry) {
    return Food(
      id: entry.id,
      name: entry.name,
      category: entry.category,
      servingSize: entry.servingSize,
      servingUnit: entry.servingUnit,
      calories: entry.calories,
      protein: entry.protein,
      carbs: entry.carbs,
      fat: entry.fat,
      fiber: entry.fiber,
      isInPantry: entry.isInPantry,
      isCustom: entry.isCustom,
      createdAt: entry.createdAt,
    );
  }
}
