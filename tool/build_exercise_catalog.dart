// Converts the upstream exercises-dataset dump into the app's own catalog
// shape (assets/data/exercise_catalog.json).
//
//   dart run tool/build_exercise_catalog.dart --input <exercises.json>
//
// Upstream: https://github.com/hasaneyldrm/exercises-dataset (MIT for the data
// structure; the images/GIFs it references are © Gym visual and need their own
// licence before they are served anywhere).
//
// Only records that map honestly onto the app's enums are emitted — anything
// needing an invented muscle, an invented equipment type, or that isn't a
// set-and-rep exercise at all is dropped and counted in the report. The intent
// is a catalog that is correct rather than large; loosen the tables below if a
// dropped group turns out to be wanted.
import 'dart:convert';
import 'dart:io';

/// Upstream `equipment` → `Equipment`. Absent key = dropped.
///
/// Props with no enum of their own (stability/bosu ball, ab roller) ride under
/// `bodyweight` because that is what the movement actually loads. Deliberately
/// absent: medicine ball, rope, tire, hammer and the cardio ergometers — all
/// would have to pretend to be equipment the app doesn't model.
const Map<String, String> kEquipment = {
  'body weight': 'bodyweight',
  'weighted': 'bodyweight',
  'stability ball': 'bodyweight',
  'bosu ball': 'bodyweight',
  'roller': 'bodyweight',
  'wheel roller': 'bodyweight',
  'dumbbell': 'dumbbell',
  'cable': 'cable',
  'barbell': 'barbell',
  'ez barbell': 'barbell',
  'olympic barbell': 'barbell',
  'trap bar': 'barbell',
  'leverage machine': 'machine',
  'smith machine': 'machine',
  'sled machine': 'machine',
  'assisted': 'machine',
  'band': 'band',
  'resistance band': 'band',
  'kettlebell': 'kettlebell',
};

/// Upstream `target` → primary `Muscle`. Absent key = dropped.
///
/// `delts` is resolved per-exercise by [shoulderHead]: upstream has one delt
/// bucket, the app has three. Deliberately absent: cardiovascular system,
/// adductors, abductors, serratus anterior and levator scapulae — the app has
/// no muscle for any of them, and filing them under a neighbour would put them
/// on the wrong part of the body map.
const Map<String, String> kTarget = {
  'abs': 'abs',
  'pectorals': 'chest',
  'biceps': 'biceps',
  'glutes': 'glutes',
  'triceps': 'triceps',
  'upper back': 'upperBack',
  'lats': 'lats',
  'calves': 'calves',
  'quads': 'quads',
  'forearms': 'forearms',
  'hamstrings': 'hamstrings',
  'traps': 'traps',
  'spine': 'lowerBack', // upstream files back extensions here
};

/// Upstream `secondary_muscles` → `Muscle`. Absent key = that one entry is
/// skipped; the exercise itself still ships.
///
/// Upstream uses a third vocabulary here, looser than `target` and with its own
/// synonyms (traps/trapezius, lats/latissimus dorsi). Anatomical near-misses are
/// folded onto the nearest modelled muscle; anything that would land on the
/// wrong region (ankles, feet, shins, groin, neck, wrists) is left out.
const Map<String, String> kSecondary = {
  'abdominals': 'abs',
  'lower abs': 'abs',
  'core': 'abs',
  'obliques': 'obliques',
  'biceps': 'biceps',
  'brachialis': 'biceps',
  'triceps': 'triceps',
  'forearms': 'forearms',
  'grip muscles': 'forearms',
  'wrist extensors': 'forearms',
  'wrist flexors': 'forearms',
  'chest': 'chest',
  'upper chest': 'chest',
  'lats': 'lats',
  'latissimus dorsi': 'lats',
  'upper back': 'upperBack',
  'rhomboids': 'upperBack',
  'back': 'upperBack',
  'traps': 'traps',
  'trapezius': 'traps',
  'lower back': 'lowerBack',
  'shoulders': 'frontDelts',
  'deltoids': 'frontDelts',
  'rotator cuff': 'rearDelts',
  'rear deltoids': 'rearDelts',
  'glutes': 'glutes',
  'hamstrings': 'hamstrings',
  'quadriceps': 'quads',
  'hip flexors': 'quads',
  'calves': 'calves',
  'soleus': 'calves',
};

/// `Muscle` → `MuscleCategory`, mirroring `Muscle.category` in the app. Derived
/// from the mapped muscle rather than upstream's `body_part` so the row can't
/// contradict itself.
const Map<String, String> kCategory = {
  'chest': 'chest',
  'lats': 'back',
  'upperBack': 'back',
  'traps': 'back',
  'lowerBack': 'back',
  'frontDelts': 'shoulders',
  'sideDelts': 'shoulders',
  'rearDelts': 'shoulders',
  'biceps': 'arms',
  'triceps': 'arms',
  'forearms': 'arms',
  'abs': 'core',
  'obliques': 'core',
  'quads': 'legs',
  'hamstrings': 'legs',
  'glutes': 'legs',
  'calves': 'legs',
  'fullBody': 'cardio',
};

/// Isometrics, which the app tracks in seconds rather than reps.
///
/// Deliberately narrow. "Hang" is a bar position in weightlifting (hang clean)
/// and "hanging" prefixes rep work (hanging leg raise), so neither can imply a
/// hold on its own — only an explicit "dead hang" does.
final RegExp kTimed = RegExp(
  r'\b(plank|hold|isometric|wall sit|l-sit|dead hang|static)\b',
  caseSensitive: false,
);

/// A plank reached *through* a movement is a rep, not a hold — "push-up to
/// side plank" is counted, not timed.
final RegExp kPlankTransition =
    RegExp(r'\bto\b.*\bplank\b', caseSensitive: false);

/// Mobility work — real movements, but not something you log sets and reps for.
final RegExp kStretch = RegExp(r'\bstretch(es|ing)?\b', caseSensitive: false);

final RegExp kRear = RegExp(
  r'rear delt|rear lateral|rear deltoid|reverse fly|reverse pec|face pull|'
  r'bent[- ]over lateral|posterior|rear raise',
  caseSensitive: false,
);
final RegExp kSide =
    RegExp(r'lateral|side raise|upright row|side delt', caseSensitive: false);

/// Upstream has a single `delts` bucket; the app separates the three heads, so
/// recover it from the movement. Presses and front raises load the front head,
/// which is also the safest default for anything unrecognised.
String shoulderHead(String name) {
  if (kRear.hasMatch(name)) return 'rearDelts';
  if (kSide.hasMatch(name)) return 'sideDelts';
  return 'frontDelts';
}

/// Upstream names are raw: lowercase, a couple of typos, and four with cp1251
/// mojibake where a degree sign should be.
String cleanName(String raw) {
  var name = raw
      .replaceAll('в°', '°') // cp1251 mojibake for the degree sign
      .replaceAllMapped(
          RegExp(r'\bv\.\s*(\d+)', caseSensitive: false), (m) => 'V${m[1]}')
      .replaceAll('sitted', 'seated')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  // Title case, leaving acronyms and anything already mixed-case alone.
  const keepLower = {'with', 'on', 'to', 'the', 'and', 'of', 'in', 'or', 'at'};
  final words = name.split(' ');
  name = [
    for (var i = 0; i < words.length; i++)
      _titleWord(words[i], first: i == 0, keepLower: keepLower),
  ].join(' ');
  return name;
}

String _titleWord(String word, {required bool first, required Set<String> keepLower}) {
  if (word.isEmpty) return word;
  final lower = word.toLowerCase();
  if (!first && keepLower.contains(lower)) return lower;
  if (lower == 'ez') return 'EZ';
  if (lower == 'pov' || lower == '(pov)') return word.toUpperCase();
  if (RegExp(r'^v\d+$', caseSensitive: false).hasMatch(word)) {
    return word.toUpperCase();
  }
  // Capitalise each hyphenated part too, so "sit-up" reads "Sit-Up".
  return word
      .split('-')
      .map(_capitaliseFirstLetter)
      .join('-');
}

/// Uppercases the first letter, skipping any leading bracket or digit.
String _capitaliseFirstLetter(String part) {
  final idx = part.indexOf(RegExp('[a-zA-Z]'));
  if (idx < 0) return part;
  return part.substring(0, idx) +
      part[idx].toUpperCase() +
      part.substring(idx + 1);
}

void main(List<String> args) {
  final inputPath = _arg(args, '--input');
  final outputPath = _arg(args, '--output') ?? 'assets/data/exercise_catalog.json';
  if (inputPath == null) {
    stderr.writeln('usage: dart run tool/build_exercise_catalog.dart '
        '--input <exercises.json> [--output <path>]');
    exit(64);
  }

  final source = jsonDecode(File(inputPath).readAsStringSync()) as List<dynamic>;
  final out = <Map<String, dynamic>>[];
  final dropped = <String, int>{};
  final unmappedSecondary = <String, int>{};
  void drop(String reason) =>
      dropped[reason] = (dropped[reason] ?? 0) + 1;

  for (final raw in source) {
    final row = raw as Map<String, dynamic>;
    final name = row['name'] as String;

    if (kStretch.hasMatch(name)) {
      drop('stretch (not a logged exercise)');
      continue;
    }

    final sourceEquipment = row['equipment'] as String;
    final equipment = kEquipment[sourceEquipment];
    if (equipment == null) {
      drop('equipment not modelled: $sourceEquipment');
      continue;
    }

    final target = row['target'] as String;
    final primary =
        target == 'delts' ? shoulderHead(name) : kTarget[target];
    if (primary == null) {
      drop('muscle not modelled: $target');
      continue;
    }

    final steps = ((row['instruction_steps'] as Map)['en'] as List)
        .cast<String>()
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (steps.isEmpty) {
      drop('no English instructions');
      continue;
    }

    // Keyed off the *source* equipment: "weighted" bodyweight work (weighted
    // dips, weighted chin-ups) still carries load, and "assisted" machine work
    // still has a stack to set.
    final String tracking;
    if (kTimed.hasMatch(name) && !kPlankTransition.hasMatch(name)) {
      tracking = 'timed';
    } else if (const {
      'body weight',
      'stability ball',
      'bosu ball',
      'roller',
      'wheel roller',
    }.contains(sourceEquipment)) {
      tracking = 'repsOnly';
    } else {
      tracking = 'weightReps';
    }

    final secondary = <String>[];
    for (final entry in (row['secondary_muscles'] as List).cast<String>()) {
      final mapped = kSecondary[entry];
      if (mapped == null) {
        unmappedSecondary[entry] = (unmappedSecondary[entry] ?? 0) + 1;
        continue;
      }
      if (mapped != primary && !secondary.contains(mapped)) {
        secondary.add(mapped);
      }
    }

    out.add({
      // Namespaced so imported rows can never collide with the curated
      // `seed_*` catalog, and so a re-import is idempotent.
      'id': 'gv_${row['id']}',
      'name': cleanName(name),
      'primaryMuscle': primary,
      'secondaryMuscles': secondary,
      'category': kCategory[primary],
      'equipment': equipment,
      'tracking': tracking,
      // Upstream carries no setup text or coaching cues; the app renders those
      // sections only when they are non-empty.
      'prepInstructions': '',
      'executionSteps': steps,
      'formTips': const <String>[],
      // Paths are relative on purpose: prefix them with whatever base URL the
      // media ends up being served from.
      'media': {
        'image': row['image'],
        'gif': row['gif_url'],
      },
    });
  }

  out.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

  final catalog = {
    'schema': 1,
    'generatedAt': DateTime.now().toUtc().toIso8601String(),
    'source': {
      'name': 'hasaneyldrm/exercises-dataset',
      'url': 'https://github.com/hasaneyldrm/exercises-dataset',
      'dataLicense': 'MIT',
      'mediaAttribution': '© Gym visual — https://gymvisual.com/',
      'mediaNotice': 'Images and GIFs are © Gym visual and are NOT covered by '
          'the MIT licence. Obtain a licence from gymvisual.com before hosting '
          'or serving them.',
    },
    'count': out.length,
    'exercises': out,
  };

  final file = File(outputPath)..createSync(recursive: true);
  file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(catalog), flush: true);

  final kept = out.length;
  final total = source.length;
  stdout.writeln('kept $kept of $total (${(100 * kept / total).round()}%) '
      '→ $outputPath '
      '(${(file.lengthSync() / 1048576).toStringAsFixed(2)} MB)');

  stdout.writeln('\ndropped:');
  final reasons = dropped.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  for (final e in reasons) {
    stdout.writeln('  ${e.value.toString().padLeft(4)}  ${e.key}');
  }

  stdout.writeln('\nbreakdown of what shipped:');
  for (final field in ['tracking', 'equipment', 'category', 'primaryMuscle']) {
    final counts = <String, int>{};
    for (final e in out) {
      final k = e[field] as String;
      counts[k] = (counts[k] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    stdout.writeln('  $field: '
        '${sorted.map((e) => '${e.key} ${e.value}').join(', ')}');
  }

  if (unmappedSecondary.isNotEmpty) {
    final sorted = unmappedSecondary.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    stdout.writeln('\nsecondary muscles skipped (exercise still shipped):');
    stdout.writeln(
        '  ${sorted.map((e) => '${e.key} ${e.value}').join(', ')}');
  }
}

String? _arg(List<String> args, String flag) {
  final i = args.indexOf(flag);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
}
