import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/daos/session_dao.dart';
import '../../../../core/enums/enums.dart';
import '../../data/meal_log_repository.dart';
import '../../data/water_repository.dart';
import '../../domain/models/food.dart';
import '../../domain/models/meal_log.dart';
import '../../domain/services/food_swap_service.dart';
import 'daily_diet_state.dart';

@injectable
class DailyDietCubit extends Cubit<DailyDietState> {
  DailyDietCubit(
    this._repository,
    this._waterRepository,
    this._sessionDao,
  ) : super(DailyDietState(selectedDate: DateTime.now())) {
    _subscribeToDay(state.selectedDate);
  }

  final MealLogRepository _repository;
  final WaterRepository _waterRepository;
  final SessionDao _sessionDao;

  StreamSubscription? _logSub;
  StreamSubscription? _waterSub;

  void _subscribeToDay(DateTime date) {
    _logSub?.cancel();
    _waterSub?.cancel();

    emit(state.copyWith(isLoading: true, selectedDate: date));

    _logSub = _repository.watchLogsForDate(date).listen((logs) {
      emit(state.copyWith(logs: logs, isLoading: false));
    });

    _waterSub = _waterRepository.watchWater(date).listen((ml) {
      emit(state.copyWith(waterMl: ml));
    });

    _loadWorkoutSessions(date);
  }

  Future<void> _loadWorkoutSessions(DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day).millisecondsSinceEpoch;
    final endOfDay =
        DateTime(date.year, date.month, date.day, 23, 59, 59, 999).millisecondsSinceEpoch;

    try {
      final sessions = await _sessionDao.getSessionsBetween(startOfDay, endOfDay);
      emit(state.copyWith(workoutSessions: sessions));
    } catch (_) {}
  }

  void setDate(DateTime date) => _subscribeToDay(date);

  void previousDay() {
    final prev = state.selectedDate.subtract(const Duration(days: 1));
    _subscribeToDay(prev);
  }

  void nextDay() {
    final next = state.selectedDate.add(const Duration(days: 1));
    _subscribeToDay(next);
  }

  void goToToday() {
    _subscribeToDay(DateTime.now());
  }

  Future<void> addWater(int ml) async {
    try {
      final newTotal = await _waterRepository.addWater(state.selectedDate, ml);
      emit(state.copyWith(waterMl: newTotal));
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to update water: $e'));
    }
  }

  Future<void> removeWater(int ml) => addWater(-ml);

  Future<void> logFood({
    required Food food,
    required MealType mealType,
    required double amount,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.logFood(
        food: food,
        mealType: mealType,
        amount: amount,
        date: state.selectedDate,
      );
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to log food: $e'));
    }
  }

  Future<void> logQuickEntry({
    required String name,
    required MealType mealType,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.logQuickEntry(
        name: name,
        mealType: mealType,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        date: state.selectedDate,
      );
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to log quick entry: $e'));
    }
  }

  /// Swaps an existing logged meal item with an equivalent macro substitute.
  Future<void> swapFood({
    required MealLog oldLog,
    required FoodSwapOption newOption,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.deleteLog(oldLog.id);
      await _repository.logFood(
        food: newOption.food,
        mealType: oldLog.mealType,
        amount: newOption.amount,
        date: state.selectedDate,
      );
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to swap food: $e'));
    }
  }

  Future<void> toggleEaten(String id, bool isEaten) async {
    try {
      await _repository.toggleEaten(id, isEaten);
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to toggle eaten: $e'));
    }
  }

  Future<void> deleteLog(String id) async {
    try {
      await _repository.deleteLog(id);
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to delete log: $e'));
    }
  }

  Future<void> copyYesterday() async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.copyYesterday(state.selectedDate);
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to copy yesterday: $e'));
    }
  }

  Future<void> loadWeeklyAdherence({
    required int targetCalories,
    required int targetProtein,
  }) async {
    try {
      final adherence = await _repository.getWeeklyAdherence(
        referenceDate: state.selectedDate,
        targetCalories: targetCalories,
        targetProtein: targetProtein,
      );
      emit(state.copyWith(weeklyAdherence: adherence));
    } catch (_) {}
  }

  @override
  Future<void> close() {
    _logSub?.cancel();
    _waterSub?.cancel();
    return super.close();
  }
}
