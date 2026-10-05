import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/enums/enums.dart';
import '../../data/diet_repository.dart';
import '../../domain/services/tdee_calculator.dart';
import 'diet_goal_state.dart';

@injectable
class DietGoalCubit extends Cubit<DietGoalState> {
  DietGoalCubit(this._repository) : super(const DietGoalState()) {
    _calculator = const TdeeCalculator();
    _recalculateInitial();
    _subscription = _repository.watchActiveGoal().listen((goal) {
      emit(state.copyWith(
        activeGoal: goal,
        clearActiveGoal: goal == null,
        isLoading: false,
      ));
    });
  }

  final DietRepository _repository;
  late final TdeeCalculator _calculator;
  late final StreamSubscription _subscription;

  void _recalculateInitial() {
    final targets = _calculator.calculate(
      weightKg: state.calculatorWeightKg,
      activity: state.calculatorActivity,
      goal: state.calculatorGoalType,
      gender: state.calculatorGender,
    );
    emit(state.copyWith(calculatedTargets: targets));
  }

  void updateCalculator({
    double? weightKg,
    DietGoalType? goalType,
    ActivityLevel? activity,
    Gender? gender,
  }) {
    final newWeight = weightKg ?? state.calculatorWeightKg;
    final newGoal = goalType ?? state.calculatorGoalType;
    final newActivity = activity ?? state.calculatorActivity;
    final newGender = gender ?? state.calculatorGender;

    final targets = _calculator.calculate(
      weightKg: newWeight,
      activity: newActivity,
      goal: newGoal,
      gender: newGender,
    );

    emit(state.copyWith(
      calculatorWeightKg: newWeight,
      calculatorGoalType: newGoal,
      calculatorActivity: newActivity,
      calculatorGender: newGender,
      calculatedTargets: targets,
    ));
  }

  Future<void> saveCalculatedGoal() async {
    final targets = state.calculatedTargets ??
        _calculator.calculate(
          weightKg: state.calculatorWeightKg,
          activity: state.calculatorActivity,
          goal: state.calculatorGoalType,
          gender: state.calculatorGender,
        );

    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.saveCalculatedGoal(
        goalType: state.calculatorGoalType,
        targetCalories: targets.targetCalories,
        proteinGrams: targets.proteinGrams,
        carbsGrams: targets.carbsGrams,
        fatGrams: targets.fatGrams,
        weightKg: state.calculatorWeightKg,
        activityLevel: state.calculatorActivity,
        gender: state.calculatorGender,
      );
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to save goal: $e'));
    }
  }

  Future<void> saveManualGoal({
    required int calories,
    required int protein,
    required int carbs,
    required int fat,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.saveManualGoal(
        targetCalories: calories,
        proteinGrams: protein,
        carbsGrams: carbs,
        fatGrams: fat,
      );
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to save goal: $e'));
    }
  }

  Future<void> saveBaselineDefault() async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.saveBaselineGoal();
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to save baseline: $e'));
    }
  }

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}
