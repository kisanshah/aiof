import 'dart:convert';

import 'package:aiof/core/enums/enums.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

/// Guards `assets/data/exercise_catalog.json` — the imported catalog generated
/// by `tool/build_exercise_catalog.dart`. The file is data, not code, so
/// nothing else would catch a value that no longer resolves to an enum after a
/// regeneration or an upstream refresh.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, dynamic> catalog;
  late List<Map<String, dynamic>> exercises;

  setUpAll(() async {
    catalog = jsonDecode(
      await rootBundle.loadString('assets/data/exercise_catalog.json'),
    ) as Map<String, dynamic>;
    exercises = (catalog['exercises'] as List).cast<Map<String, dynamic>>();
  });

  T? byName<T extends Enum>(List<T> values, Object? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }

  test('envelope carries what an importer needs', () {
    expect(catalog['schema'], 1);
    expect(catalog['count'], exercises.length);
    expect(exercises, isNotEmpty);
    // The media licence has to travel with the data — it is not ours to serve.
    expect(catalog['source']['mediaAttribution'], contains('Gym visual'));
  });

  test('every enum value resolves against the app enums', () {
    for (final e in exercises) {
      final name = e['name'];
      expect(byName(Muscle.values, e['primaryMuscle']), isNotNull,
          reason: 'primaryMuscle on $name');
      expect(byName(Equipment.values, e['equipment']), isNotNull,
          reason: 'equipment on $name');
      expect(byName(TrackingType.values, e['tracking']), isNotNull,
          reason: 'tracking on $name');
      expect(byName(MuscleCategory.values, e['category']), isNotNull,
          reason: 'category on $name');
      for (final m in (e['secondaryMuscles'] as List)) {
        expect(byName(Muscle.values, m), isNotNull,
            reason: 'secondary "$m" on $name');
      }
    }
  });

  test('category always agrees with the primary muscle', () {
    for (final e in exercises) {
      final muscle = byName(Muscle.values, e['primaryMuscle'])!;
      expect(e['category'], muscle.category.name,
          reason: '${e['name']} is filed under the wrong category');
    }
  });

  test('a secondary muscle never repeats the primary', () {
    for (final e in exercises) {
      final secondary = (e['secondaryMuscles'] as List).cast<String>();
      expect(secondary, isNot(contains(e['primaryMuscle'])),
          reason: '${e['name']} lists its primary muscle twice');
      expect(secondary.toSet().length, secondary.length,
          reason: '${e['name']} repeats a secondary muscle');
    }
  });

  test('ids are unique and cannot collide with the curated seed catalog', () {
    final ids = exercises.map((e) => e['id'] as String).toList();
    expect(ids.toSet().length, ids.length, reason: 'duplicate id');
    for (final id in ids) {
      expect(id, startsWith('gv_'));
      // The seeded catalog uses `seed_<slug>`; routines and history reference
      // these ids, so the two namespaces must never overlap.
      expect(id, isNot(startsWith('seed_')));
    }
  });

  test('every exercise is renderable', () {
    for (final e in exercises) {
      final name = e['name'] as String;
      expect(name.trim(), name);
      expect(name, isNotEmpty);
      // The detail sheet has nothing to show without steps.
      final steps = (e['executionSteps'] as List).cast<String>();
      expect(steps, isNotEmpty, reason: '$name has no instructions');
      for (final step in steps) {
        expect(step.trim(), isNotEmpty, reason: '$name has a blank step');
      }
      // Upstream carries no setup text or cues; the sheet hides empty sections.
      expect(e['prepInstructions'], isA<String>());
      expect(e['formTips'], isEmpty);
    }
  });

  test('names survived the upstream encoding corruption', () {
    for (final e in exercises) {
      final name = e['name'] as String;
      expect(name, isNot(contains('в°')), reason: 'mojibake in $name');
      expect(name, isNot(matches(RegExp(r'\bv\.\s*\d', caseSensitive: false))),
          reason: 'un-normalised variant suffix in $name');
      expect(name, isNot(contains('sitted')), reason: 'typo in $name');
    }
  });

  test('timed tracking is reserved for actual holds', () {
    final timed = exercises.where((e) => e['tracking'] == 'timed');
    expect(timed, isNotEmpty);
    for (final e in timed) {
      final name = (e['name'] as String).toLowerCase();
      expect(
        RegExp(r'plank|isometric|l-sit|wall sit|hold|dead hang|static')
            .hasMatch(name),
        isTrue,
        reason: '${e['name']} is tracked as a hold but does not read like one',
      );
      // "Hang" is a bar position (hang clean) and "hanging" prefixes rep work,
      // so neither may leak into the timed bucket.
      expect(RegExp(r'\bhang(ing)? (clean|snatch|pull|leg|knee)').hasMatch(name),
          isFalse,
          reason: '${e['name']} is rep work, not a hold');
    }
  });

  test('media paths stay relative so they can be rehosted', () {
    for (final e in exercises) {
      final media = e['media'] as Map<String, dynamic>;
      expect(media['image'], startsWith('images/'));
      expect(media['gif'], startsWith('videos/'));
    }
  });
}
