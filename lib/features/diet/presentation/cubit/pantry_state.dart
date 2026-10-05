import 'package:equatable/equatable.dart';

import '../../../../core/enums/enums.dart';
import '../../domain/models/food.dart';

class PantryState extends Equatable {
  const PantryState({
    this.isLoading = true,
    this.pantryFoods = const [],
    this.allCatalogFoods = const [],
    this.selectedCategory,
    this.searchQuery = '',
    this.isSaving = false,
    this.errorMessage,
  });

  final bool isLoading;
  final List<Food> pantryFoods;
  final List<Food> allCatalogFoods;
  final FoodCategory? selectedCategory;
  final String searchQuery;
  final bool isSaving;
  final String? errorMessage;

  /// Visible foods in the My Pantry view according to active filter & search.
  List<Food> get filteredPantryFoods {
    return pantryFoods.where((food) {
      final matchesCategory = selectedCategory == null || food.category == selectedCategory;
      final matchesQuery = searchQuery.isEmpty ||
          food.name.toLowerCase().contains(searchQuery.toLowerCase().trim());
      return matchesCategory && matchesQuery;
    }).toList();
  }

  /// Visible catalog foods in the Stock Your Pantry selector.
  List<Food> get filteredCatalogFoods {
    if (searchQuery.isEmpty) return allCatalogFoods;
    return allCatalogFoods.where((food) {
      return food.name.toLowerCase().contains(searchQuery.toLowerCase().trim());
    }).toList();
  }

  int get pantryCount => pantryFoods.length;

  PantryState copyWith({
    bool? isLoading,
    List<Food>? pantryFoods,
    List<Food>? allCatalogFoods,
    FoodCategory? selectedCategory,
    bool clearCategory = false,
    String? searchQuery,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PantryState(
      isLoading: isLoading ?? this.isLoading,
      pantryFoods: pantryFoods ?? this.pantryFoods,
      allCatalogFoods: allCatalogFoods ?? this.allCatalogFoods,
      selectedCategory: clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      searchQuery: searchQuery ?? this.searchQuery,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        isLoading,
        pantryFoods,
        allCatalogFoods,
        selectedCategory,
        searchQuery,
        isSaving,
        errorMessage,
      ];
}
