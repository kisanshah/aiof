import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:injectable/injectable.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../daos/food_dao.dart';
import '../daos/meta_dao.dart';

/// Loads the bundled food catalog into the master food table on first launch.
///
/// Mirrors [ExerciseCatalogImporter]: the document is read from an asset today
/// and could come from a URL later, rows are upserted by id (meal logs hold a
/// soft reference to those ids), and the version is recorded so a cold start
/// after the first costs one small query instead of parsing the file again.
@lazySingleton
class FoodCatalogImporter {
  FoodCatalogImporter(this._foodDao, this._metaDao);

  final FoodDao _foodDao;
  final MetaDao _metaDao;

  static const String assetPath = 'assets/data/food_catalog.json';
  static const String versionKey = 'food_catalog_version';

  /// Schema of the bundled catalog. Bumped whenever the shape of a food
  /// changes — which is what tells an install that already imported an older
  /// catalog to read the asset again rather than short-circuiting forever.
  static const int catalogSchema = 2;

  Future<int> ensureImported() async {
    final stored = await _metaDao.get(versionKey);
    if (stored != null && stored.startsWith('$catalogSchema:')) return 0;
    return importFromJson(await rootBundle.loadString(assetPath));
  }

  /// Re-imports regardless of the stored version — for a hosted catalog or a
  /// forced refresh.
  Future<int> importFromJson(String document) async {
    final doc = jsonDecode(document) as Map<String, dynamic>;
    final entries = (doc['foods'] as List?)?.cast<Map<String, dynamic>>();
    if (entries == null || entries.isEmpty) return 0;

    final rows = <FoodsCompanion>[];
    for (final entry in entries) {
      final row = _toCompanion(entry);
      // A hosted catalog can outrun the installed app; skip what this build
      // can't read rather than losing the whole import.
      if (row != null) rows.add(row);
    }
    if (rows.isEmpty) return 0;

    await _foodDao.upsertAll(rows);
    await _metaDao.set(versionKey, _versionOf(doc));
    return rows.length;
  }

  String _versionOf(Map<String, dynamic> doc) =>
      '${doc['schema'] ?? 0}:${doc['generatedAt'] ?? ''}';

  FoodsCompanion? _toCompanion(Map<String, dynamic> e) {
    final id = e['id'];
    final name = e['name'];
    final serving = e['servingLabel'];
    if (id is! String || id.isEmpty) return null;
    if (name is! String || name.isEmpty) return null;
    if (serving is! String || serving.isEmpty) return null;

    final category = _byName(FoodCategory.values, e['category']);
    if (category == null) return null;

    final calories = _num(e['calories']);
    final protein = _num(e['protein']);
    final carbs = _num(e['carbs']);
    final fat = _num(e['fat']);
    if (calories == null || protein == null || carbs == null || fat == null) {
      return null;
    }

    return FoodsCompanion.insert(
      id: id,
      name: name,
      brand: Value(e['brand'] as String?),
      category: category,
      servingLabel: serving,
      servingGrams: Value(_num(e['servingGrams'])),
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      fiber: Value(_num(e['fiber'])),
      portionLabel: Value(e['portionLabel'] as String?),
      portionGrams: Value(_num(e['portionGrams'])),
      isCustom: const Value(false),
      createdAt: 0,
    );
  }

  static double? _num(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static T? _byName<T extends Enum>(List<T> values, Object? name) {
    if (name is! String) return null;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
