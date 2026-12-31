import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/app_database.dart';
import '../../data/food_repository.dart';

/// Drives food search and recent foods inside the add-food sheet.
@injectable
class FoodSearchCubit extends Cubit<FoodSearchState> {
  FoodSearchCubit(this._repository) : super(const FoodSearchState());

  final FoodRepository _repository;

  Future<void> loadRecent() async {
    final recent = await _repository.recentFoods();
    if (!isClosed) {
      emit(state.copyWith(recent: recent, isLoading: false));
    }
  }

  Future<void> search(String term) async {
    if (term.trim().isEmpty) {
      emit(state.copyWith(results: const []));
      return;
    }
    final results = await _repository.search(term);
    if (!isClosed) {
      emit(state.copyWith(results: results));
    }
  }
}

class FoodSearchState extends Equatable {
  const FoodSearchState({
    this.recent = const [],
    this.results = const [],
    this.isLoading = true,
  });

  final List<FoodEntry> recent;
  final List<FoodEntry> results;
  final bool isLoading;

  FoodSearchState copyWith({
    List<FoodEntry>? recent,
    List<FoodEntry>? results,
    bool? isLoading,
  }) {
    return FoodSearchState(
      recent: recent ?? this.recent,
      results: results ?? this.results,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [recent, results, isLoading];
}
