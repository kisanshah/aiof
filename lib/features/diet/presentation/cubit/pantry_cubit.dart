import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/enums/enums.dart';
import '../../data/food_repository.dart';
import 'pantry_state.dart';

@injectable
class PantryCubit extends Cubit<PantryState> {
  PantryCubit(this._repository) : super(const PantryState()) {
    _init();
  }

  final FoodRepository _repository;
  StreamSubscription? _catalogSub;
  StreamSubscription? _pantrySub;

  void _init() {
    _catalogSub = _repository.watchAll().listen((all) {
      emit(state.copyWith(allCatalogFoods: all));
    });

    _pantrySub = _repository.watchPantry().listen((pantry) {
      emit(state.copyWith(
        pantryFoods: pantry,
        isLoading: false,
      ));
    });
  }

  void selectCategory(FoodCategory? category) {
    if (state.selectedCategory == category) {
      emit(state.copyWith(clearCategory: true));
    } else {
      emit(state.copyWith(selectedCategory: category));
    }
  }

  void search(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  Future<void> togglePantry(String id, bool inPantry) async {
    try {
      await _repository.togglePantry(id, inPantry);
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to update pantry: $e'));
    }
  }

  Future<void> savePantrySelection(List<String> inPantryIds) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.bulkUpdatePantry(inPantryIds);
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to save pantry: $e'));
    }
  }

  Future<void> createCustomFood({
    required String name,
    required FoodCategory category,
    required double servingSize,
    required String servingUnit,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
    double? fiber,
  }) async {
    emit(state.copyWith(isSaving: true, clearError: true));
    try {
      await _repository.createCustomFood(
        name: name,
        category: category,
        servingSize: servingSize,
        servingUnit: servingUnit,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        fiber: fiber,
        inPantry: true,
      );
      emit(state.copyWith(isSaving: false));
    } catch (e) {
      emit(state.copyWith(isSaving: false, errorMessage: 'Failed to create food: $e'));
    }
  }

  Future<void> deleteCustomFood(String id) async {
    try {
      await _repository.deleteCustomFood(id);
    } catch (e) {
      emit(state.copyWith(errorMessage: 'Failed to delete food: $e'));
    }
  }

  @override
  Future<void> close() {
    _catalogSub?.cancel();
    _pantrySub?.cancel();
    return super.close();
  }
}
