// Emits the bundled food catalog (assets/data/food_catalog.json).
//
//   dart run tool/build_food_catalog.dart
//
// Unlike the exercise catalog there is no upstream dataset — this list is
// hand-curated, and deliberately leads with Indian home cooking. A generic
// nutrition database gives you forty breakfast cereals and no chapati, which
// makes the whole feature unusable for the way most of its users actually eat.
//
// PORTIONS
// A weighed or poured food may also declare a named portion — 'scoop' at 30 g,
// 'tsp' at 5 g, 'glass' at 250 ml. These are exact, product- or
// convention-defined measures, unlike the bowls and plates this catalog used
// to be built on, and they exist only as a shortcut to the right number of
// grams. What gets stored is always the measured amount.
//
// UNITS
// Every food is measured in one of three real units, never a vessel:
//
//   'piece'  countable things — a chapati, an egg, a banana. Macros are for
//            ONE piece, and `grams` records roughly what it weighs.
//   'g'      anything weighed. Macros are per 100 g.
//   'ml'     anything poured. Macros are per 100 ml.
//
// An earlier version catalogued curries and dals by the bowl. A bowl is not a
// measurement — two households differ by half again — so the numbers it
// produced could not be compared or carried forward.
//
// Figures are rounded, home-style approximations drawn from common nutrition
// tables. They are good enough to steer a bulk or a cut; they are not lab
// values, and portion variance dwarfs the rounding error anyway.
import 'dart:convert';
import 'dart:io';

class F {
  const F(
    this.name,
    this.category,
    this.unit,
    this.kcal,
    this.protein,
    this.carbs,
    this.fat, {
    this.grams,
    this.brand,
    this.portion,
    this.portionGrams,
  });

  final String name;
  final String category;

  /// 'piece', 'g' or 'ml'.
  final String unit;

  /// Per piece, or per 100 g / 100 ml.
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  /// Weight of one piece. Null for weighed and poured foods, where the serving
  /// is 100 by definition.
  final double? grams;
  final String? brand;

  /// A named portion this food is normally taken in — the scoop in the tub, a
  /// teaspoon, a 250 ml glass. The stored amount is still grams or millilitres;
  /// this only gives the user a one-tap way to reach the right number, because
  /// nobody measures whey into a bowl of 100 g.
  final String? portion;
  final double? portionGrams;

  /// How much of [unit] one serving is: a single piece, or 100 g / 100 ml.
  double get servingSize => unit == 'piece' ? 1 : 100;
}

const List<F> kFoods = [
  F('Chapati', 'staple', 'piece', 104, 3.1, 20, 1.5, grams: 40),
  F('Chapati with ghee', 'staple', 'piece', 142, 3.1, 20, 5.7, grams: 44),
  F('Phulka', 'staple', 'piece', 72, 2.4, 15, 0.4, grams: 30),
  F('Paratha', 'staple', 'piece', 210, 4.5, 28, 8.5, grams: 65),
  F('Aloo paratha', 'staple', 'piece', 260, 5.5, 36, 10, grams: 100),
  F('Naan', 'staple', 'piece', 260, 8, 45, 5, grams: 90),
  F('Puri', 'staple', 'piece', 85, 1.5, 10, 4.5, grams: 25),
  F('Rice, cooked', 'staple', 'g', 133.3, 2.8, 29.3, 0.3, portion: 'bowl', portionGrams: 150),
  F('Brown rice, cooked', 'staple', 'g', 120, 3, 25.3, 0.9, portion: 'bowl', portionGrams: 150),
  F('Jeera rice', 'staple', 'g', 160, 2.9, 29.3, 3.3),
  F('Veg pulao', 'staple', 'g', 156.2, 3.1, 26.2, 4.4),
  F('Veg biryani', 'staple', 'g', 140, 3, 22, 4.3, portion: 'plate', portionGrams: 300),
  F('Khichdi', 'staple', 'g', 116.7, 3.9, 19.4, 2.5),
  F('Poha', 'staple', 'g', 135, 2.5, 24, 3.5, portion: 'plate', portionGrams: 200),
  F('Upma', 'staple', 'g', 125, 3, 19, 4, portion: 'plate', portionGrams: 200),
  F('Idli', 'staple', 'piece', 58, 2, 12, 0.3, grams: 40),
  F('Plain dosa', 'staple', 'piece', 165, 4, 25, 5.5, grams: 85),
  F('Masala dosa', 'staple', 'piece', 290, 6, 42, 11, grams: 150),
  F('Uttapam', 'staple', 'piece', 200, 5, 30, 6.5, grams: 120),
  F('Bread, white', 'staple', 'piece', 70, 2.4, 13, 0.9, grams: 28),
  F('Bread, brown', 'staple', 'piece', 75, 3.2, 13, 1.1, grams: 30),
  F('Oats, dry', 'staple', 'g', 375, 13.2, 67.5, 6.8, portion: 'serving', portionGrams: 40),
  F('Muesli', 'staple', 'g', 380, 10, 64, 10, portion: 'serving', portionGrams: 50),
  F('Cornflakes', 'staple', 'g', 366.7, 6.7, 83.3, 1, portion: 'serving', portionGrams: 30),
  F('Pasta, cooked', 'staple', 'g', 146.7, 5.3, 28.7, 0.9),
  F('Instant noodles', 'staple', 'g', 542.9, 11.4, 74.3, 21.4, portion: 'pack', portionGrams: 70),
  F('Sabudana khichdi', 'staple', 'g', 166.7, 1.7, 27.8, 5.6),

  F('Dal tadka', 'protein', 'g', 100, 5.3, 13.3, 3, portion: 'bowl', portionGrams: 150),
  F('Dal fry', 'protein', 'g', 113.3, 5.3, 13.3, 4.3, portion: 'bowl', portionGrams: 150),
  F('Moong dal', 'protein', 'g', 93.3, 6, 12.7, 2, portion: 'bowl', portionGrams: 150),
  F('Toor dal', 'protein', 'g', 100, 5.7, 14, 2.3, portion: 'bowl', portionGrams: 150),
  F('Rajma curry', 'protein', 'g', 131.2, 5.6, 17.5, 4.4, portion: 'bowl', portionGrams: 160),
  F('Chole', 'protein', 'g', 143.8, 6.2, 18.8, 5, portion: 'bowl', portionGrams: 160),
  F('Boiled chana', 'protein', 'g', 150, 8.3, 22.5, 2.5),
  F('Sambar', 'protein', 'g', 86.7, 4, 12, 2.7, portion: 'bowl', portionGrams: 150),
  F('Sprouts', 'protein', 'g', 100, 7, 16, 1),
  F('Soya chunks, cooked', 'protein', 'g', 180, 24, 12, 1.5),

  F('Mixed veg curry (home-style)', 'vegetable', 'g', 120, 2.7, 10.7, 7.3, portion: 'bowl', portionGrams: 150),
  F('Dry veg sabzi (home-style)', 'vegetable', 'g', 92.3, 2.3, 9.2, 5.4, portion: 'bowl', portionGrams: 130),
  F('Aloo sabzi', 'vegetable', 'g', 120, 2, 16, 5.3),
  F('Bhindi masala', 'vegetable', 'g', 107.1, 2.1, 8.6, 7.1),
  F('Baingan bharta', 'vegetable', 'g', 106.7, 2, 8.7, 7.3),
  F('Cabbage sabzi', 'vegetable', 'g', 78.6, 2.1, 7.9, 4.6),
  F('Lauki sabzi', 'vegetable', 'g', 66.7, 1.3, 6.7, 4),
  F('Gobi sabzi', 'vegetable', 'g', 92.9, 2.1, 8.6, 5.7),
  F('Palak paneer', 'vegetable', 'g', 166.7, 7.3, 6.7, 12.7, portion: 'bowl', portionGrams: 150),
  F('Matar paneer', 'vegetable', 'g', 168.8, 7.5, 9.4, 11.2, portion: 'bowl', portionGrams: 160),
  F('Paneer butter masala', 'vegetable', 'g', 206.2, 7.5, 8.8, 16.2, portion: 'bowl', portionGrams: 160),
  F('Salad, mixed raw', 'vegetable', 'g', 40, 1.5, 8, 0.3),

  F('Raita', 'dairy', 'g', 75, 3.3, 5.8, 4.2),

  F('Boiled egg', 'protein', 'piece', 78, 6.3, 0.6, 5.3, grams: 50),
  F('Egg omelette (2 eggs)', 'protein', 'g', 183.3, 10.8, 1.2, 15),
  F('Egg bhurji (2 eggs)', 'protein', 'g', 171.4, 9.3, 2.9, 13.6),
  F('Egg white', 'protein', 'piece', 17, 3.6, 0.2, 0.1, grams: 33),
  F('Chicken breast, cooked', 'protein', 'g', 165, 31, 0, 3.6),
  F('Chicken curry', 'protein', 'g', 162.5, 12.5, 4.4, 10.6, portion: 'bowl', portionGrams: 160),
  F('Tandoori chicken', 'protein', 'piece', 190, 24, 3, 9, grams: 120),

  F('Chicken biryani', 'staple', 'g', 157.6, 7.3, 18.8, 5.8, portion: 'plate', portionGrams: 330),

  F('Fish, grilled', 'protein', 'g', 140, 24, 0, 4.5),
  F('Fish curry', 'protein', 'g', 137.5, 11.9, 4.4, 8.1, portion: 'bowl', portionGrams: 160),
  F('Mutton curry', 'protein', 'g', 200, 13.1, 3.8, 15, portion: 'bowl', portionGrams: 160),
  F('Prawns, cooked', 'protein', 'g', 100, 20, 1, 1.5),

  F('Milk, full fat', 'dairy', 'ml', 61, 3.2, 4.8, 3.3, portion: 'glass', portionGrams: 250),
  F('Milk, toned', 'dairy', 'ml', 48, 3.2, 4.8, 1.8, portion: 'glass', portionGrams: 250),
  F('Curd', 'dairy', 'g', 66.7, 3.7, 4.7, 3.3, portion: 'bowl', portionGrams: 150),
  F('Greek yogurt', 'dairy', 'g', 97, 9, 4, 5, portion: 'cup', portionGrams: 170),
  F('Buttermilk', 'dairy', 'ml', 20, 1.2, 2.2, 0.5, portion: 'glass', portionGrams: 250),
  F('Sweet lassi', 'dairy', 'ml', 88, 2.4, 12.8, 2.8, portion: 'glass', portionGrams: 250),
  F('Paneer', 'dairy', 'g', 265, 18, 3.5, 20),

  F('Tofu', 'protein', 'g', 145, 16, 3, 8),

  F('Cheese slice', 'dairy', 'piece', 70, 4, 1, 5.5, grams: 20),

  F('Ghee', 'other', 'g', 900, 0, 0, 100, portion: 'tsp', portionGrams: 5),
  F('Butter', 'other', 'g', 720, 0, 0, 80, portion: 'tsp', portionGrams: 5),

  F('Banana', 'fruit', 'piece', 105, 1.3, 27, 0.4, grams: 118),
  F('Apple', 'fruit', 'piece', 95, 0.5, 25, 0.3, grams: 180),
  F('Orange', 'fruit', 'piece', 62, 1.2, 15, 0.2, grams: 130),
  F('Mango', 'fruit', 'piece', 200, 2.8, 50, 1.3, grams: 200),
  F('Papaya', 'fruit', 'g', 40, 0.5, 10, 0.1),
  F('Watermelon', 'fruit', 'g', 30.7, 0.6, 7.3, 0.1),
  F('Grapes', 'fruit', 'g', 66.7, 0.7, 17.3, 0.1),
  F('Guava', 'fruit', 'piece', 68, 2.6, 14, 1, grams: 120),
  F('Pomegranate', 'fruit', 'g', 83.3, 1.7, 18.7, 1.2),
  F('Dates', 'fruit', 'piece', 23, 0.2, 6, 0, grams: 8),
  F('Mixed fruit bowl', 'fruit', 'g', 60, 0.8, 14.7, 0.3),

  F('Almonds', 'snack', 'piece', 7, 0.3, 0.2, 0.6, grams: 1.2),
  F('Cashews', 'snack', 'piece', 9, 0.3, 0.5, 0.7, grams: 1.6),
  F('Walnuts', 'snack', 'piece', 13, 0.3, 0.3, 1.3, grams: 2),
  F('Peanuts', 'snack', 'g', 566.7, 25, 16.7, 46.7, portion: 'handful', portionGrams: 30),
  F('Peanut butter', 'snack', 'g', 593.8, 25, 21.9, 50, portion: 'tbsp', portionGrams: 16),
  F('Tea biscuit', 'snack', 'piece', 25, 0.4, 4, 0.9, grams: 5),
  F('Rusk', 'snack', 'piece', 45, 1, 8, 1, grams: 12),
  F('Samosa', 'snack', 'piece', 260, 4, 30, 14, grams: 100),
  F('Pakora', 'snack', 'g', 320, 7, 28, 20),
  F('Potato chips', 'snack', 'g', 535.7, 6.4, 53.6, 35.7, portion: 'pack', portionGrams: 28),
  F('Namkeen', 'snack', 'g', 533.3, 13.3, 53.3, 30, portion: 'serving', portionGrams: 30),
  F('Dark chocolate', 'snack', 'piece', 55, 0.7, 5, 3.5, grams: 10),
  F('Gulab jamun', 'snack', 'piece', 150, 2, 22, 6, grams: 45),
  F('Protein bar', 'snack', 'piece', 220, 20, 22, 7, grams: 60),

  F('Tea with milk and sugar', 'drink', 'ml', 60, 1.3, 8, 2.3, portion: 'cup', portionGrams: 150),
  F('Coffee with milk and sugar', 'drink', 'ml', 66.7, 1.7, 8.7, 2.7, portion: 'cup', portionGrams: 150),
  F('Black coffee', 'drink', 'ml', 3.3, 0.2, 0.5, 0, portion: 'cup', portionGrams: 150),
  F('Green tea', 'drink', 'ml', 1.3, 0, 0.3, 0, portion: 'cup', portionGrams: 150),
  F('Orange juice', 'drink', 'ml', 44, 0.7, 10.4, 0.2, portion: 'glass', portionGrams: 250),
  F('Cola', 'drink', 'ml', 42.4, 0, 10.6, 0, portion: 'can', portionGrams: 330),
  F('Coconut water', 'drink', 'ml', 18, 0.7, 3.6, 0.2, portion: 'glass', portionGrams: 250),

  F('Whey protein', 'supplement', 'g', 400, 80, 6.7, 5, portion: 'scoop', portionGrams: 30),
  F('Mass gainer', 'supplement', 'g', 380, 15, 75, 3, portion: 'scoop', portionGrams: 100),
  F('Creatine monohydrate', 'supplement', 'g', 0, 0, 0, 0, portion: 'tsp', portionGrams: 5),
  F('BCAA', 'supplement', 'g', 285.7, 71.4, 0, 0, portion: 'scoop', portionGrams: 7),

  F('Cooking oil', 'other', 'g', 900, 0, 0, 100, portion: 'tsp', portionGrams: 5),
  F('Sugar', 'other', 'g', 400, 0, 100, 0, portion: 'tsp', portionGrams: 4),
  F('Honey', 'other', 'g', 300, 0, 82.9, 0, portion: 'tsp', portionGrams: 7),
  F('Tomato ketchup', 'other', 'g', 133.3, 1.3, 33.3, 0, portion: 'tbsp', portionGrams: 15),
  F('Mayonnaise', 'other', 'g', 678.6, 0.7, 3.6, 71.4, portion: 'tbsp', portionGrams: 14),
];

String slug(String name) {
  final base = name
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  return 'food_$base';
}

void main(List<String> args) {
  final outputPath = args.isNotEmpty && args[0] == '--output'
      ? args[1]
      : 'assets/data/food_catalog.json';

  const units = {'piece', 'g', 'ml'};
  final seen = <String>{};
  final rows = <Map<String, dynamic>>[];
  for (final f in kFoods) {
    if (!units.contains(f.unit)) {
      stderr.writeln('${f.name}: "${f.unit}" is not a real unit');
      exit(1);
    }
    final id = slug(f.name);
    if (!seen.add(id)) {
      stderr.writeln('duplicate id: $id (${f.name})');
      exit(1);
    }
    rows.add({
      'id': id,
      'name': f.name,
      if (f.brand != null) 'brand': f.brand,
      'category': f.category,
      'servingLabel': f.unit,
      // Grams (or millilitres) in one serving — 100 for weighed and poured
      // foods, the piece's own weight for countable ones.
      'servingGrams': f.grams ?? 100,
      if (f.portion != null) 'portionLabel': f.portion,
      if (f.portionGrams != null) 'portionGrams': f.portionGrams,
      'calories': f.kcal,
      'protein': f.protein,
      'carbs': f.carbs,
      'fat': f.fat,
    });
  }
  rows.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

  final catalog = {
    'schema': 2,
    'generatedAt': DateTime.now().toUtc().toIso8601String(),
    'count': rows.length,
    'note': 'Hand-curated. Macros are per piece, per 100 g or per 100 ml — '
        'see servingLabel. Approximate home-style values.',
    'foods': rows,
  };

  final file = File(outputPath)..createSync(recursive: true);
  file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(catalog), flush: true);

  final byUnit = <String, int>{};
  for (final r in rows) {
    final u = r['servingLabel'] as String;
    byUnit[u] = (byUnit[u] ?? 0) + 1;
  }
  stdout.writeln('${rows.length} foods → $outputPath '
      '(${(file.lengthSync() / 1024).toStringAsFixed(0)} KB)');
  stdout.writeln(byUnit.entries.map((e) => '${e.key} ${e.value}').join(', '));
}
