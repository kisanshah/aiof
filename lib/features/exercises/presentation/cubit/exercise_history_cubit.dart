import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/app_database.dart';
import '../../data/exercise_repository.dart';

/// Loads completed session sets for a single exercise in the detail sheet.
@injectable
class ExerciseHistoryCubit extends Cubit<ExerciseHistoryState> {
  ExerciseHistoryCubit(this._repository) : super(const ExerciseHistoryState());

  final ExerciseRepository _repository;

  Future<void> load(String exerciseId) async {
    emit(const ExerciseHistoryState(isLoading: true));
    try {
      final sets = await _repository.completedSetsForExercise(exerciseId);
      final sorted = [...sets]
        ..sort((a, b) => (b.completedAt ?? 0).compareTo(a.completedAt ?? 0));
      if (!isClosed) {
        emit(ExerciseHistoryState(sets: sorted, isLoading: false));
      }
    } catch (_) {
      if (!isClosed) {
        emit(const ExerciseHistoryState(isLoading: false, hasError: true));
      }
    }
  }
}

class ExerciseHistoryState extends Equatable {
  const ExerciseHistoryState({
    this.sets = const [],
    this.isLoading = true,
    this.hasError = false,
  });

  final List<SessionSet> sets;
  final bool isLoading;
  final bool hasError;

  @override
  List<Object?> get props => [sets, isLoading, hasError];
}
