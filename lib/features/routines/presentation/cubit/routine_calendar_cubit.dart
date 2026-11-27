import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../history/data/history_repository.dart';
import '../../../history/domain/history_models.dart';
import '../../domain/streak_models.dart';

/// Manages calendar month selection, active day plotting, and streak calculation
/// for the routine archive calendar.
@injectable
class RoutineCalendarCubit extends Cubit<RoutineCalendarState> {
  RoutineCalendarCubit(this._repository)
      : super(RoutineCalendarState.initial());

  final HistoryRepository _repository;

  /// Loads all historical sessions and calculates streak statistics.
  Future<void> load() async {
    emit(state.copyWith(isLoading: true));
    final entries = await _repository.loadHistory(filter: HistoryFilter.all);

    // Group entries by day (at midnight)
    final byDay = <DateTime, List<WorkoutHistoryEntry>>{};
    for (final entry in entries) {
      final key = DateTime(
        entry.startedAt.year,
        entry.startedAt.month,
        entry.startedAt.day,
      );
      (byDay[key] ??= []).add(entry);
    }

    final streakInfo = StreakCalculator.calculate(
      entries: entries,
      currentMonth: state.selectedMonth,
    );

    emit(state.copyWith(
      isLoading: false,
      allSessions: entries,
      sessionsByDay: byDay,
      streakInfo: streakInfo,
    ));
  }

  /// Changes the currently displayed month by [monthDelta] (e.g. -1 or +1).
  void changeMonth(int monthDelta) {
    final current = state.selectedMonth;
    final nextMonth = DateTime(current.year, current.month + monthDelta, 1);
    final streakInfo = StreakCalculator.calculate(
      entries: state.allSessions,
      currentMonth: nextMonth,
    );
    emit(state.copyWith(
      selectedMonth: nextMonth,
      streakInfo: streakInfo,
    ));
  }

  /// Sets the selected date to display its workouts.
  void selectDate(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    emit(state.copyWith(selectedDate: normalized));
  }

  /// Jumps back to current month and selects today.
  void jumpToToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final currentMonth = DateTime(now.year, now.month, 1);
    final streakInfo = StreakCalculator.calculate(
      entries: state.allSessions,
      currentMonth: currentMonth,
    );
    emit(state.copyWith(
      selectedMonth: currentMonth,
      selectedDate: today,
      streakInfo: streakInfo,
    ));
  }
}

class RoutineCalendarState extends Equatable {
  const RoutineCalendarState({
    required this.selectedMonth,
    required this.selectedDate,
    this.isLoading = true,
    this.allSessions = const [],
    this.sessionsByDay = const {},
    this.streakInfo = const StreakInfo.empty(),
  });

  factory RoutineCalendarState.initial() {
    final now = DateTime.now();
    return RoutineCalendarState(
      selectedMonth: DateTime(now.year, now.month, 1),
      selectedDate: DateTime(now.year, now.month, now.day),
    );
  }

  final DateTime selectedMonth;
  final DateTime selectedDate;
  final bool isLoading;
  final List<WorkoutHistoryEntry> allSessions;
  final Map<DateTime, List<WorkoutHistoryEntry>> sessionsByDay;
  final StreakInfo streakInfo;

  /// Workouts completed on the currently selected date.
  List<WorkoutHistoryEntry> get selectedDateWorkouts {
    final key = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    return sessionsByDay[key] ?? const [];
  }

  RoutineCalendarState copyWith({
    DateTime? selectedMonth,
    DateTime? selectedDate,
    bool? isLoading,
    List<WorkoutHistoryEntry>? allSessions,
    Map<DateTime, List<WorkoutHistoryEntry>>? sessionsByDay,
    StreakInfo? streakInfo,
  }) {
    return RoutineCalendarState(
      selectedMonth: selectedMonth ?? this.selectedMonth,
      selectedDate: selectedDate ?? this.selectedDate,
      isLoading: isLoading ?? this.isLoading,
      allSessions: allSessions ?? this.allSessions,
      sessionsByDay: sessionsByDay ?? this.sessionsByDay,
      streakInfo: streakInfo ?? this.streakInfo,
    );
  }

  @override
  List<Object?> get props => [
        selectedMonth,
        selectedDate,
        isLoading,
        allSessions,
        sessionsByDay,
        streakInfo,
      ];
}

