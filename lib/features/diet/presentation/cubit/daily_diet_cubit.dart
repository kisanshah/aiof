import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../data/meal_log_repository.dart';
import '../../domain/day_totals.dart';

/// Drives the Today screen: which day is shown, what was logged on it, and the
/// running totals.
@injectable
class DailyDietCubit extends Cubit<DailyDietState> {
  DailyDietCubit(this._repository)
      : super(DailyDietState(day: _todayAtMidnight()));

  final MealLogRepository _repository;
  StreamSubscription<List<MealLogEntry>>? _sub;

  static DateTime _todayAtMidnight() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  void load() => _watch(state.day);

  void selectDay(DateTime day) =>
      _watch(DateTime(day.year, day.month, day.day));

  void previousDay() => selectDay(state.day.subtract(const Duration(days: 1)));

  /// Moving past today is pointless — you can't log food you haven't eaten.
  void nextDay() {
    if (state.isToday) return;
    selectDay(state.day.add(const Duration(days: 1)));
  }

  void _watch(DateTime day) {
    emit(state.copyWith(day: day, isLoading: true));
    _sub?.cancel();
    _sub = _repository.watchDay(day).listen((entries) {
      emit(DailyDietState(
        day: day,
        entries: entries,
        totals: DayTotals.of(entries),
        isLoading: false,
      ));
    });
  }

  Future<void> logFood({
    required FoodEntry food,
    required double servings,
    required MealType mealType,
  }) {
    return _repository.logFood(
      food: food,
      servings: servings,
      mealType: mealType,
      day: state.day,
    );
  }

  Future<void> logEstimate({
    required String name,
    required double calories,
    required MealType mealType,
    double protein = 0,
    double carbs = 0,
    double fat = 0,
  }) {
    return _repository.logEstimate(
      name: name,
      calories: calories,
      mealType: mealType,
      day: state.day,
      protein: protein,
      carbs: carbs,
      fat: fat,
    );
  }

  Future<void> updateServings(MealLogEntry entry, double servings) =>
      _repository.updateServings(entry, servings);

  Future<void> updateMacros(
    MealLogEntry entry, {
    required double calories,
    required double protein,
    required double carbs,
    required double fat,
  }) =>
      _repository.updateMacros(entry,
          calories: calories, protein: protein, carbs: carbs, fat: fat);

  Future<void> moveToMeal(MealLogEntry entry, MealType mealType) =>
      _repository.moveToMeal(entry, mealType);

  Future<void> remove(String id) => _repository.remove(id);

  /// Copies the previous day onto the one being viewed.
  Future<int> copyPreviousDay() => _repository.copyDay(
        from: state.day.subtract(const Duration(days: 1)),
        to: state.day,
      );

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}

class DailyDietState extends Equatable {
  const DailyDietState({
    required this.day,
    this.entries = const [],
    this.totals = const DayTotals(),
    this.isLoading = false,
  });

  final DateTime day;
  final List<MealLogEntry> entries;
  final DayTotals totals;
  final bool isLoading;

  bool get isToday {
    final now = DateTime.now();
    return day.year == now.year && day.month == now.month && day.day == now.day;
  }

  Map<MealType, List<MealLogEntry>> get byMeal => groupByMeal(entries);

  DailyDietState copyWith({
    DateTime? day,
    List<MealLogEntry>? entries,
    DayTotals? totals,
    bool? isLoading,
  }) {
    return DailyDietState(
      day: day ?? this.day,
      entries: entries ?? this.entries,
      totals: totals ?? this.totals,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [day, entries, totals, isLoading];
}
