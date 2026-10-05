import 'package:equatable/equatable.dart';

import '../../../../core/enums/enums.dart';

/// Domain model representing the user's active nutritional targets and goal profile.
class DietGoal extends Equatable {
  const DietGoal({
    required this.id,
    required this.goalType,
    required this.targetCalories,
    required this.proteinGrams,
    required this.carbsGrams,
    required this.fatGrams,
    this.weightKg,
    this.activityLevel,
    this.gender,
    required this.createdAt,
    required this.updatedAt,
    this.isActive = true,
  });

  final String id;
  final DietGoalType goalType;
  final int targetCalories;
  final int proteinGrams;
  final int carbsGrams;
  final int fatGrams;
  final double? weightKg;
  final ActivityLevel? activityLevel;
  final Gender? gender;
  final int createdAt;
  final int updatedAt;
  final bool isActive;

  /// Default baseline target if user skips setup.
  factory DietGoal.standardBaseline({required String id}) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return DietGoal(
      id: id,
      goalType: DietGoalType.maintain,
      targetCalories: 2000,
      proteinGrams: 150,
      carbsGrams: 200,
      fatGrams: 65,
      weightKg: 70.0,
      activityLevel: ActivityLevel.moderate,
      gender: Gender.male,
      createdAt: now,
      updatedAt: now,
      isActive: true,
    );
  }

  DietGoal copyWith({
    String? id,
    DietGoalType? goalType,
    int? targetCalories,
    int? proteinGrams,
    int? carbsGrams,
    int? fatGrams,
    double? weightKg,
    ActivityLevel? activityLevel,
    Gender? gender,
    int? createdAt,
    int? updatedAt,
    bool? isActive,
  }) {
    return DietGoal(
      id: id ?? this.id,
      goalType: goalType ?? this.goalType,
      targetCalories: targetCalories ?? this.targetCalories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      weightKg: weightKg ?? this.weightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      gender: gender ?? this.gender,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [
        id,
        goalType,
        targetCalories,
        proteinGrams,
        carbsGrams,
        fatGrams,
        weightKg,
        activityLevel,
        gender,
        createdAt,
        updatedAt,
        isActive,
      ];
}
