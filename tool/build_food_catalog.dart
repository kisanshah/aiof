// Emits the bundled food catalog (assets/data/food_catalog.json).
//
//   dart run tool/build_food_catalog.dart
//
// Unlike the exercise catalog there is no upstream dataset — this list is
// hand-curated, and deliberately leads with Indian home cooking. A generic
// nutrition database gives you forty breakfast cereals and no chapati, which
// makes the whole feature unusable for the way most of its users actually eat.
//
// Every row is ONE household serving, because home food is counted (four
// chapati, two eggs, one katori of dal), not weighed. `grams` is informational
// only — it lets someone sanity-check a portion, never a required input.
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
    this.serving,
    this.kcal,
    this.protein,
    this.carbs,
    this.fat, {
    this.grams,
    this.brand,
  });

  final String name;
  final String category;
  final String serving;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
  final double? grams;
  final String? brand;
}

const List<F> kFoods = [
  // ── Staples & grains ──────────────────────────────────────────────────
  F('Chapati', 'staple', 'piece', 104, 3.1, 20, 1.5, grams: 40),
  F('Chapati with ghee', 'staple', 'piece', 142, 3.1, 20, 5.7, grams: 44),
  F('Phulka', 'staple', 'piece', 72, 2.4, 15, 0.4, grams: 30),
  F('Paratha', 'staple', 'piece', 210, 4.5, 28, 8.5, grams: 65),
  F('Aloo paratha', 'staple', 'piece', 260, 5.5, 36, 10, grams: 100),
  F('Naan', 'staple', 'piece', 260, 8, 45, 5, grams: 90),
  F('Puri', 'staple', 'piece', 85, 1.5, 10, 4.5, grams: 25),
  F('Rice, cooked', 'staple', 'katori', 200, 4.2, 44, 0.4, grams: 150),
  F('Brown rice, cooked', 'staple', 'katori', 180, 4.5, 38, 1.4, grams: 150),
  F('Jeera rice', 'staple', 'katori', 240, 4.4, 44, 5, grams: 150),
  F('Veg pulao', 'staple', 'katori', 250, 5, 42, 7, grams: 160),
  F('Veg biryani', 'staple', 'plate', 420, 9, 66, 13, grams: 300),
  F('Khichdi', 'staple', 'katori', 210, 7, 35, 4.5, grams: 180),
  F('Poha', 'staple', 'plate', 270, 5, 48, 7, grams: 200),
  F('Upma', 'staple', 'plate', 250, 6, 38, 8, grams: 200),
  F('Idli', 'staple', 'piece', 58, 2, 12, 0.3, grams: 40),
  F('Plain dosa', 'staple', 'piece', 165, 4, 25, 5.5, grams: 85),
  F('Masala dosa', 'staple', 'piece', 290, 6, 42, 11, grams: 150),
  F('Uttapam', 'staple', 'piece', 200, 5, 30, 6.5, grams: 120),
  F('Bread, white', 'staple', 'slice', 70, 2.4, 13, 0.9, grams: 28),
  F('Bread, brown', 'staple', 'slice', 75, 3.2, 13, 1.1, grams: 30),
  F('Oats, dry', 'staple', 'serving', 150, 5.3, 27, 2.7, grams: 40),
  F('Muesli', 'staple', 'serving', 190, 5, 32, 5, grams: 50),
  F('Cornflakes', 'staple', 'serving', 110, 2, 25, 0.3, grams: 30),
  F('Pasta, cooked', 'staple', 'katori', 220, 8, 43, 1.3, grams: 150),
  F('Instant noodles', 'staple', 'pack', 380, 8, 52, 15, grams: 70),
  F('Sabudana khichdi', 'staple', 'katori', 300, 3, 50, 10, grams: 180),

  // ── Dals & legumes ────────────────────────────────────────────────────
  F('Dal tadka', 'protein', 'katori', 150, 8, 20, 4.5, grams: 150),
  F('Dal fry', 'protein', 'katori', 170, 8, 20, 6.5, grams: 150),
  F('Moong dal', 'protein', 'katori', 140, 9, 19, 3, grams: 150),
  F('Toor dal', 'protein', 'katori', 150, 8.5, 21, 3.5, grams: 150),
  F('Rajma curry', 'protein', 'katori', 210, 9, 28, 7, grams: 160),
  F('Chole', 'protein', 'katori', 230, 10, 30, 8, grams: 160),
  F('Boiled chana', 'protein', 'katori', 180, 10, 27, 3, grams: 120),
  F('Sambar', 'protein', 'katori', 130, 6, 18, 4, grams: 150),
  F('Sprouts', 'protein', 'katori', 100, 7, 16, 1, grams: 100),
  F('Soya chunks, cooked', 'protein', 'katori', 180, 24, 12, 1.5, grams: 100),

  // ── Vegetable dishes ──────────────────────────────────────────────────
  F('Mixed veg curry (home-style)', 'vegetable', 'katori', 180, 4, 16, 11,
      grams: 150),
  F('Dry veg sabzi (home-style)', 'vegetable', 'katori', 120, 3, 12, 7,
      grams: 130),
  F('Aloo sabzi', 'vegetable', 'katori', 180, 3, 24, 8, grams: 150),
  F('Bhindi masala', 'vegetable', 'katori', 150, 3, 12, 10, grams: 140),
  F('Baingan bharta', 'vegetable', 'katori', 160, 3, 13, 11, grams: 150),
  F('Cabbage sabzi', 'vegetable', 'katori', 110, 3, 11, 6.5, grams: 140),
  F('Lauki sabzi', 'vegetable', 'katori', 100, 2, 10, 6, grams: 150),
  F('Gobi sabzi', 'vegetable', 'katori', 130, 3, 12, 8, grams: 140),
  F('Palak paneer', 'vegetable', 'katori', 250, 11, 10, 19, grams: 150),
  F('Matar paneer', 'vegetable', 'katori', 270, 12, 15, 18, grams: 160),
  F('Paneer butter masala', 'vegetable', 'katori', 330, 12, 14, 26, grams: 160),
  F('Salad, mixed raw', 'vegetable', 'katori', 40, 1.5, 8, 0.3, grams: 100),
  F('Raita', 'dairy', 'katori', 90, 4, 7, 5, grams: 120),

  // ── Meat, fish & eggs ─────────────────────────────────────────────────
  F('Boiled egg', 'protein', 'piece', 78, 6.3, 0.6, 5.3, grams: 50),
  F('Egg omelette (2 eggs)', 'protein', 'serving', 220, 13, 1.5, 18,
      grams: 120),
  F('Egg bhurji (2 eggs)', 'protein', 'serving', 240, 13, 4, 19, grams: 140),
  F('Egg white', 'protein', 'piece', 17, 3.6, 0.2, 0.1, grams: 33),
  F('Chicken breast, cooked', 'protein', '100 g', 165, 31, 0, 3.6, grams: 100),
  F('Chicken curry', 'protein', 'katori', 260, 20, 7, 17, grams: 160),
  F('Tandoori chicken', 'protein', 'piece', 190, 24, 3, 9, grams: 120),
  F('Chicken biryani', 'staple', 'plate', 520, 24, 62, 19, grams: 330),
  F('Fish, grilled', 'protein', '100 g', 140, 24, 0, 4.5, grams: 100),
  F('Fish curry', 'protein', 'katori', 220, 19, 7, 13, grams: 160),
  F('Mutton curry', 'protein', 'katori', 320, 21, 6, 24, grams: 160),
  F('Prawns, cooked', 'protein', '100 g', 100, 20, 1, 1.5, grams: 100),

  // ── Dairy ─────────────────────────────────────────────────────────────
  F('Milk, full fat', 'dairy', '100 ml', 61, 3.2, 4.8, 3.3, grams: 100),
  F('Milk, toned', 'dairy', '100 ml', 48, 3.2, 4.8, 1.8, grams: 100),
  F('Curd', 'dairy', 'katori', 100, 5.5, 7, 5, grams: 150),
  F('Greek yogurt', 'dairy', '100 g', 97, 9, 4, 5, grams: 100),
  F('Buttermilk', 'dairy', 'glass', 40, 2.5, 4.5, 1, grams: 200),
  F('Sweet lassi', 'dairy', 'glass', 220, 6, 32, 7, grams: 250),
  F('Paneer', 'dairy', '100 g', 265, 18, 3.5, 20, grams: 100),
  F('Tofu', 'protein', '100 g', 145, 16, 3, 8, grams: 100),
  F('Cheese slice', 'dairy', 'slice', 70, 4, 1, 5.5, grams: 20),
  F('Ghee', 'other', 'tsp', 45, 0, 0, 5, grams: 5),
  F('Butter', 'other', 'tsp', 36, 0, 0, 4, grams: 5),

  // ── Fruit ─────────────────────────────────────────────────────────────
  F('Banana', 'fruit', 'piece', 105, 1.3, 27, 0.4, grams: 118),
  F('Apple', 'fruit', 'piece', 95, 0.5, 25, 0.3, grams: 180),
  F('Orange', 'fruit', 'piece', 62, 1.2, 15, 0.2, grams: 130),
  F('Mango', 'fruit', 'piece', 200, 2.8, 50, 1.3, grams: 200),
  F('Papaya', 'fruit', 'katori', 60, 0.7, 15, 0.2, grams: 150),
  F('Watermelon', 'fruit', 'katori', 46, 0.9, 11, 0.2, grams: 150),
  F('Grapes', 'fruit', 'katori', 100, 1, 26, 0.2, grams: 150),
  F('Guava', 'fruit', 'piece', 68, 2.6, 14, 1, grams: 120),
  F('Pomegranate', 'fruit', 'katori', 125, 2.5, 28, 1.8, grams: 150),
  F('Dates', 'fruit', 'piece', 23, 0.2, 6, 0, grams: 8),
  F('Mixed fruit bowl', 'fruit', 'katori', 90, 1.2, 22, 0.4, grams: 150),

  // ── Nuts & snacks ─────────────────────────────────────────────────────
  F('Almonds', 'snack', '10 pieces', 70, 2.6, 2.4, 6, grams: 12),
  F('Cashews', 'snack', '10 pieces', 90, 3, 5, 7, grams: 16),
  F('Walnuts', 'snack', '5 halves', 65, 1.5, 1.4, 6.5, grams: 10),
  F('Peanuts', 'snack', 'handful', 170, 7.5, 5, 14, grams: 30),
  F('Peanut butter', 'snack', 'tbsp', 95, 4, 3.5, 8, grams: 16),
  F('Tea biscuit', 'snack', 'piece', 25, 0.4, 4, 0.9, grams: 5),
  F('Rusk', 'snack', 'piece', 45, 1, 8, 1, grams: 12),
  F('Samosa', 'snack', 'piece', 260, 4, 30, 14, grams: 100),
  F('Pakora', 'snack', 'katori', 320, 7, 28, 20, grams: 100),
  F('Potato chips', 'snack', 'small pack', 150, 1.8, 15, 10, grams: 28),
  F('Namkeen', 'snack', 'serving', 160, 4, 16, 9, grams: 30),
  F('Dark chocolate', 'snack', 'square', 55, 0.7, 5, 3.5, grams: 10),
  F('Gulab jamun', 'snack', 'piece', 150, 2, 22, 6, grams: 45),
  F('Protein bar', 'snack', 'bar', 220, 20, 22, 7, grams: 60),

  // ── Drinks ────────────────────────────────────────────────────────────
  F('Tea with milk and sugar', 'drink', 'cup', 90, 2, 12, 3.5, grams: 150),
  F('Coffee with milk and sugar', 'drink', 'cup', 100, 2.5, 13, 4, grams: 150),
  F('Black coffee', 'drink', 'cup', 5, 0.3, 0.8, 0, grams: 150),
  F('Green tea', 'drink', 'cup', 2, 0, 0.4, 0, grams: 150),
  F('Orange juice', 'drink', 'glass', 110, 1.7, 26, 0.5, grams: 250),
  F('Cola', 'drink', 'can', 140, 0, 35, 0, grams: 330),
  F('Coconut water', 'drink', 'glass', 45, 1.7, 9, 0.5, grams: 250),

  // ── Supplements ───────────────────────────────────────────────────────
  F('Whey protein', 'supplement', 'scoop', 120, 24, 2, 1.5, grams: 30),
  F('Mass gainer', 'supplement', 'scoop', 380, 15, 75, 3, grams: 100),
  F('Creatine monohydrate', 'supplement', 'serving', 0, 0, 0, 0, grams: 5),
  F('BCAA', 'supplement', 'scoop', 20, 5, 0, 0, grams: 7),

  // ── Cooking & condiments ──────────────────────────────────────────────
  F('Cooking oil', 'other', 'tsp', 45, 0, 0, 5, grams: 5),
  F('Sugar', 'other', 'tsp', 16, 0, 4, 0, grams: 4),
  F('Honey', 'other', 'tsp', 21, 0, 5.8, 0, grams: 7),
  F('Tomato ketchup', 'other', 'tbsp', 20, 0.2, 5, 0, grams: 15),
  F('Mayonnaise', 'other', 'tbsp', 95, 0.1, 0.5, 10, grams: 14),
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

  final seen = <String>{};
  final rows = <Map<String, dynamic>>[];
  for (final f in kFoods) {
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
      'servingLabel': f.serving,
      if (f.grams != null) 'servingGrams': f.grams,
      'calories': f.kcal,
      'protein': f.protein,
      'carbs': f.carbs,
      'fat': f.fat,
    });
  }
  rows.sort((a, b) => (a['name'] as String).compareTo(b['name'] as String));

  final catalog = {
    'schema': 1,
    'generatedAt': DateTime.now().toUtc().toIso8601String(),
    'count': rows.length,
    'note': 'Hand-curated household servings. Approximate home-style values.',
    'foods': rows,
  };

  final file = File(outputPath)..createSync(recursive: true);
  file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(catalog), flush: true);

  final byCategory = <String, int>{};
  for (final r in rows) {
    final c = r['category'] as String;
    byCategory[c] = (byCategory[c] ?? 0) + 1;
  }
  stdout.writeln('${rows.length} foods → $outputPath '
      '(${(file.lengthSync() / 1024).toStringAsFixed(0)} KB)');
  final sorted = byCategory.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  stdout.writeln(sorted.map((e) => '${e.key} ${e.value}').join(', '));
}
