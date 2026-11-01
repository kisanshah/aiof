import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:injectable/injectable.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../daos/exercise_dao.dart';
import '../daos/meta_dao.dart';

/// Loads the imported exercise catalog (`tool/build_exercise_catalog.dart`
/// output) into the master catalog on first launch.
///
/// The document is read from the bundled asset today and could just as well
/// come from a hosted URL later — [importFromJson] takes the raw document, so
/// only the source changes. Rows are upserted by id rather than replaced:
/// routines and session history reference exercises by id, and a delete would
/// take them with it.
@lazySingleton
class ExerciseCatalogImporter {
  ExerciseCatalogImporter(this._exerciseDao, this._metaDao);

  final ExerciseDao _exerciseDao;
  final MetaDao _metaDao;

  static const String assetPath = 'assets/data/exercise_catalog.json';
  static const String versionKey = 'exercise_catalog_version';

  /// Imports the bundled catalog unless the same version is already in. Returns
  /// how many rows were written.
  ///
  /// Reading and parsing ~1 MB of JSON is not something to repeat on every
  /// cold start, so the stored version short-circuits before the asset is even
  /// opened. The cost is paid once, on the launch that also seeds the curated
  /// catalog.
  Future<int> ensureImported() async {
    if (await _metaDao.get(versionKey) != null) return 0;
    return importFromJson(await rootBundle.loadString(assetPath));
  }

  /// Re-imports regardless of the stored version — for a catalog fetched from
  /// the network, or a forced refresh during testing.
  Future<int> importFromJson(String document) async {
    final doc = jsonDecode(document) as Map<String, dynamic>;
    final entries = (doc['exercises'] as List?)?.cast<Map<String, dynamic>>();
    if (entries == null || entries.isEmpty) return 0;

    final rows = <ExercisesCompanion>[];
    for (final entry in entries) {
      final row = _toCompanion(entry);
      // A document that grows a value this build of the app doesn't know is a
      // real possibility once it is served rather than bundled. Skip the row
      // instead of failing the whole import.
      if (row != null) rows.add(row);
    }
    if (rows.isEmpty) return 0;

    await _exerciseDao.upsertAll(rows);
    await _metaDao.set(versionKey, _versionOf(doc));
    return rows.length;
  }

  /// Identifies the catalog so a newer one can be told apart from what's in.
  String _versionOf(Map<String, dynamic> doc) =>
      '${doc['schema'] ?? 0}:${doc['generatedAt'] ?? ''}';

  ExercisesCompanion? _toCompanion(Map<String, dynamic> e) {
    final id = e['id'];
    final name = e['name'];
    if (id is! String || id.isEmpty || name is! String || name.isEmpty) {
      return null;
    }

    final primary = _byName(Muscle.values, e['primaryMuscle']);
    final category = _byName(MuscleCategory.values, e['category']);
    final equipment = _byName(Equipment.values, e['equipment']);
    if (primary == null || category == null || equipment == null) return null;

    final steps = _strings(e['executionSteps']);
    if (steps.isEmpty) return null;

    final secondary = <Muscle>[];
    for (final raw in (e['secondaryMuscles'] as List? ?? const [])) {
      final muscle = _byName(Muscle.values, raw);
      if (muscle != null && muscle != primary && !secondary.contains(muscle)) {
        secondary.add(muscle);
      }
    }

    return ExercisesCompanion.insert(
      id: id,
      name: name,
      primaryMuscle: primary,
      secondaryMuscles: secondary,
      category: category,
      equipment: equipment,
      executionSteps: steps,
      formTips: _strings(e['formTips']),
      createdAt: 0,
      prepInstructions: Value(e['prepInstructions'] as String? ?? ''),
      isCustom: const Value(false),
      tracking: Value(
        _byName(TrackingType.values, e['tracking']) ?? TrackingType.weightReps,
      ),
    );
  }

  static List<String> _strings(Object? value) {
    if (value is! List) return const [];
    return [
      for (final v in value)
        if (v is String && v.trim().isNotEmpty) v.trim(),
    ];
  }

  static T? _byName<T extends Enum>(List<T> values, Object? name) {
    if (name is! String) return null;
    for (final value in values) {
      if (value.name == name) return value;
    }
    return null;
  }
}
