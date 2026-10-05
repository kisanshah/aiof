import 'package:equatable/equatable.dart';

import '../../../../core/enums/enums.dart';

/// Domain entity representing a food item or recipe from the catalog or pantry.
class Food extends Equatable {
  const Food({
    required this.id,
    required this.name,
    required this.category,
    required this.servingSize,
    required this.servingUnit,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.fiber,
    this.isInPantry = false,
    this.isCustom = false,
    required this.createdAt,
  });

  final String id;
  final String name;
  final FoodCategory category;
  final double servingSize;
  final String servingUnit;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final double? fiber;
  final bool isInPantry;
  final bool isCustom;
  final int createdAt;

  /// Human-friendly representation of the default serving (e.g. "100g", "1 scoop (30g)").
  String get displayServing {
    final sizeStr = servingSize == servingSize.roundToDouble()
        ? servingSize.toInt().toString()
        : servingSize.toString();
    if (servingUnit.startsWith('(') || servingUnit.contains(sizeStr)) {
      return servingUnit;
    }
    return '$sizeStr $servingUnit';
  }

  /// Calculates scaled nutritional values for an arbitrary consumed amount.
  int caloriesFor(double amount) {
    if (servingSize <= 0) return 0;
    return ((calories * amount) / servingSize).round();
  }

  double proteinFor(double amount) {
    if (servingSize <= 0) return 0;
    return (protein * amount) / servingSize;
  }

  double carbsFor(double amount) {
    if (servingSize <= 0) return 0;
    return (carbs * amount) / servingSize;
  }

  double fatFor(double amount) {
    if (servingSize <= 0) return 0;
    return (fat * amount) / servingSize;
  }

  Food copyWith({
    String? id,
    String? name,
    FoodCategory? category,
    double? servingSize,
    String? servingUnit,
    int? calories,
    double? protein,
    double? carbs,
    double? fat,
    double? fiber,
    bool? isInPantry,
    bool? isCustom,
    int? createdAt,
  }) {
    return Food(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      servingSize: servingSize ?? this.servingSize,
      servingUnit: servingUnit ?? this.servingUnit,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      fiber: fiber ?? this.fiber,
      isInPantry: isInPantry ?? this.isInPantry,
      isCustom: isCustom ?? this.isCustom,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        category,
        servingSize,
        servingUnit,
        calories,
        protein,
        carbs,
        fat,
        fiber,
        isInPantry,
        isCustom,
        createdAt,
      ];
}
