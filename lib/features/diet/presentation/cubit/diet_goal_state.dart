import 'package:equatable/equatable.dart';

import '../../../../core/enums/enums.dart';
import '../../domain/models/diet_goal.dart';
import '../../domain/services/tdee_calculator.dart';

class DietGoalState extends Equatable {
  const DietGoalState({
    this.isLoading = true,
    this.activeGoal,
    this.calculatorWeightKg = 75.0,
    this.calculatorGoalType = DietGoalType.cut,
    this.calculatorActivity = ActivityLevel.moderate,
    this.calculatorGender = Gender.male,
    this.calculatedTargets,
    this.isSaving = false,
    this.errorMessage,
  });

  final bool isLoading;
  final DietGoal? activeGoal;
  final double calculatorWeightKg;
  final DietGoalType calculatorGoalType;
  final ActivityLevel calculatorActivity;
  final Gender calculatorGender;
  final CalculatedTargets? calculatedTargets;
  final bool isSaving;
  final String? errorMessage;

  bool get hasGoal => activeGoal != null;

  DietGoalState copyWith({
    bool? isLoading,
    DietGoal? activeGoal,
    bool clearActiveGoal = false,
    double? calculatorWeightKg,
    DietGoalType? calculatorGoalType,
    ActivityLevel? calculatorActivity,
    Gender? calculatorGender,
    CalculatedTargets? calculatedTargets,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DietGoalState(
      isLoading: isLoading ?? this.isLoading,
      activeGoal: clearActiveGoal ? null : (activeGoal ?? this.activeGoal),
      calculatorWeightKg: calculatorWeightKg ?? this.calculatorWeightKg,
      calculatorGoalType: calculatorGoalType ?? this.calculatorGoalType,
      calculatorActivity: calculatorActivity ?? this.calculatorActivity,
      calculatorGender: calculatorGender ?? this.calculatorGender,
      calculatedTargets: calculatedTargets ?? this.calculatedTargets,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        activeGoal,
        calculatorWeightKg,
        calculatorGoalType,
        calculatorActivity,
        calculatorGender,
        calculatedTargets,
        isSaving,
        errorMessage,
      ];
}
