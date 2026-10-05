import 'package:equatable/equatable.dart';

import '../../../../core/enums/enums.dart';

/// Domain entity representing a single logged food or dish entry in a daily meal slot.
class MealLog extends Equatable {
  const MealLog({
    required this.id,
    required this.date,
    required this.mealType,
    required this.foodName,
    this.foodId,
    required this.amount,
    required this.unit,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.isEaten = true,
    required this.loggedAt,
  });

  final String id;
  final String date;
  final MealType mealType;
  final String foodName;
  final String? foodId;
  final double amount;
  final String unit;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final bool isEaten;
  final int loggedAt;

  String get displayAmount {
    final amtStr =
        amount == amount.roundToDouble() ? amount.toInt().toString() : amount.toString();
    if (unit.startsWith('(') || unit.contains(amtStr)) {
      return unit;
    }
    return '$amtStr $unit';
  }

  MealLog copyWith({
    String? id,
    String? date,
    MealType? mealType,
    String? foodName,
    String? foodId,
    double? amount,
    String? unit,
    int? calories,
    double? protein,
    double? carbs,
    double? fat,
    bool? isEaten,
    int? loggedAt,
  }) {
    return MealLog(
      id: id ?? this.id,
      date: date ?? this.date,
      mealType: mealType ?? this.mealType,
      foodName: foodName ?? this.foodName,
      foodId: foodId ?? this.foodId,
      amount: amount ?? this.amount,
      unit: unit ?? this.unit,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      isEaten: isEaten ?? this.isEaten,
      loggedAt: loggedAt ?? this.loggedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        date,
        mealType,
        foodName,
        foodId,
        amount,
        unit,
        calories,
        protein,
        carbs,
        fat,
        isEaten,
        loggedAt,
      ];
}
