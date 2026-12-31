import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../data/exercise_repository.dart';

/// Drives the reactive exercise catalog: subscribes to the full list and
/// applies text search + muscle/equipment filters in-memory so results are
/// instant. Reused by the Exercises tab and the routine exercise picker.
@injectable
class ExerciseCatalogCubit extends Cubit<ExerciseCatalogState> {
  ExerciseCatalogCubit(this._repository)
      : super(const ExerciseCatalogState()) {
    _subscription = _repository.watchAll().listen((exercises) {
      emit(state.copyWith(all: exercises, loading: false));
    });
  }

  final ExerciseRepository _repository;
  late final StreamSubscription<List<Exercise>> _subscription;

  void search(String query) => emit(state.copyWith(query: query));

  void toggleCategory(MuscleCategory? category) {
    emit(state.copyWith(
      category: state.category == category ? null : category,
      clearCategory: state.category == category,
    ));
  }

  void toggleEquipment(Equipment? equipment) {
    emit(state.copyWith(
      equipment: state.equipment == equipment ? null : equipment,
      clearEquipment: state.equipment == equipment,
    ));
  }

  /// Sets the muscle filter directly (null = all) — used by the filter sheet,
  /// where tapping "All" must clear the current selection.
  void setCategory(MuscleCategory? category) => emit(
        state.copyWith(category: category, clearCategory: category == null),
      );

  /// Sets the equipment filter directly (null = any).
  void setEquipment(Equipment? equipment) => emit(
        state.copyWith(equipment: equipment, clearEquipment: equipment == null),
      );

  void clearFilters() => emit(state.copyWith(
        query: '',
        clearCategory: true,
        clearEquipment: true,
      ));

  /// Clears the muscle/equipment filters but keeps the search query — used by
  /// the filter sheet's Reset action, which shouldn't wipe the search field.
  void resetFilters() => emit(state.copyWith(
        clearCategory: true,
        clearEquipment: true,
      ));

  Future<Exercise> createCustom({
    required String name,
    required Muscle primaryMuscle,
    required Equipment equipment,
    TrackingType tracking = TrackingType.weightReps,
    String notes = '',
  }) {
    return _repository.createCustom(
      name: name,
      primaryMuscle: primaryMuscle,
      equipment: equipment,
      tracking: tracking,
      notes: notes,
    );
  }

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}

class ExerciseCatalogState extends Equatable {
  const ExerciseCatalogState({
    this.all = const [],
    this.query = '',
    this.category,
    this.equipment,
    this.loading = true,
  });

  final List<Exercise> all;
  final String query;
  final MuscleCategory? category;
  final Equipment? equipment;
  final bool loading;

  bool get hasFilters =>
      query.isNotEmpty || category != null || equipment != null;

  /// Number of active muscle/equipment filters (excludes the search query) —
  /// shown as a badge on the Exercises filter button.
  int get activeFilterCount =>
      (category != null ? 1 : 0) + (equipment != null ? 1 : 0);

  /// The catalog after applying the active search + filters.
  List<Exercise> get filtered {
    final q = query.trim().toLowerCase();
    return all.where((e) {
      if (category != null && e.category != category) return false;
      if (equipment != null && e.equipment != equipment) return false;
      if (q.isNotEmpty) {
        final haystack =
            '${e.name} ${e.primaryMuscle.label} ${e.equipment.label}'
                .toLowerCase();
        if (!haystack.contains(q)) return false;
      }
      return true;
    }).toList();
  }

  ExerciseCatalogState copyWith({
    List<Exercise>? all,
    String? query,
    MuscleCategory? category,
    Equipment? equipment,
    bool? loading,
    bool clearCategory = false,
    bool clearEquipment = false,
  }) {
    return ExerciseCatalogState(
      all: all ?? this.all,
      query: query ?? this.query,
      category: clearCategory ? null : (category ?? this.category),
      equipment: clearEquipment ? null : (equipment ?? this.equipment),
      loading: loading ?? this.loading,
    );
  }

  @override
  List<Object?> get props => [all, query, category, equipment, loading];
}
