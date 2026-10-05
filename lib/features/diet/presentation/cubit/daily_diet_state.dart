import 'package:equatable/equatable.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../domain/models/meal_log.dart';
import '../../domain/models/weekly_adherence.dart';
import '../../domain/services/diet_rebalancer.dart';

class DailyDietState extends Equatable {
  const DailyDietState({
    required this.selectedDate,
    this.isLoading = true,
    this.logs = const [],
    this.weeklyAdherence,
    this.waterMl = 0,
    this.workoutSessions = const [],
    this.isSaving = false,
    this.errorMessage,
  });

  final DateTime selectedDate;
  final bool isLoading;
  final List<MealLog> logs;
  final WeeklyAdherence? weeklyAdherence;
  final int waterMl;
  final List<WorkoutSession> workoutSessions;
  final bool isSaving;
  final String? errorMessage;

  bool get isToday {
    final now = DateTime.now();
    return selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
  }

  /// The completed workout session for today (if any).
  WorkoutSession? get completedWorkoutToday {
    final completed = workoutSessions
        .where((s) => s.status == SessionStatus.completed && s.completedAt != null)
        .toList();
    if (completed.isEmpty) return null;
    completed.sort((a, b) => b.completedAt!.compareTo(a.completedAt!));
    return completed.first;
  }

  /// Whether a workout is actively running right now.
  bool get hasActiveWorkoutNow =>
      workoutSessions.any((s) => s.status == SessionStatus.active);

  /// True if a completed workout was finished within the last 2 hours.
  bool get isPostWorkoutWindowActive {
    final workout = completedWorkoutToday;
    if (workout == null || workout.completedAt == null) return false;
    final elapsedMs = DateTime.now().millisecondsSinceEpoch - workout.completedAt!;
    return elapsedMs >= 0 && elapsedMs <= (2 * 60 * 60 * 1000); // 2 hours
  }

  List<MealLog> logsFor(MealType type) => logs.where((l) => l.mealType == type).toList();

  int get consumedCalories =>
      logs.where((l) => l.isEaten).fold(0, (sum, l) => sum + l.calories);

  double get consumedProtein =>
      logs.where((l) => l.isEaten).fold(0.0, (sum, l) => sum + l.protein);

  double get consumedCarbs =>
      logs.where((l) => l.isEaten).fold(0.0, (sum, l) => sum + l.carbs);

  double get consumedFat =>
      logs.where((l) => l.isEaten).fold(0.0, (sum, l) => sum + l.fat);

  int mealCalories(MealType type) =>
      logsFor(type).where((l) => l.isEaten).fold(0, (sum, l) => sum + l.calories);

  double mealProtein(MealType type) =>
      logsFor(type).where((l) => l.isEaten).fold(0.0, (sum, l) => sum + l.protein);

  /// Computes the live dynamic rebalance budget for upcoming meals.
  RebalanceResult calculateRebalance({
    required int targetCalories,
    required int targetProtein,
  }) {
    const rebalancer = DietRebalancer();
    final completedSlots = <MealType>{};
    for (final slot in MealType.values) {
      if (logsFor(slot).any((l) => l.isEaten)) {
        completedSlots.add(slot);
      }
    }
    return rebalancer.calculate(
      targetCalories: targetCalories,
      targetProtein: targetProtein,
      consumedCalories: consumedCalories,
      consumedProtein: consumedProtein,
      completedMealTypes: completedSlots,
    );
  }

  DailyDietState copyWith({
    DateTime? selectedDate,
    bool? isLoading,
    List<MealLog>? logs,
    WeeklyAdherence? weeklyAdherence,
    int? waterMl,
    List<WorkoutSession>? workoutSessions,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DailyDietState(
      selectedDate: selectedDate ?? this.selectedDate,
      isLoading: isLoading ?? this.isLoading,
      logs: logs ?? this.logs,
      weeklyAdherence: weeklyAdherence ?? this.weeklyAdherence,
      waterMl: waterMl ?? this.waterMl,
      workoutSessions: workoutSessions ?? this.workoutSessions,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        selectedDate,
        isLoading,
        logs,
        weeklyAdherence,
        waterMl,
        workoutSessions,
        isSaving,
        errorMessage,
      ];
}
