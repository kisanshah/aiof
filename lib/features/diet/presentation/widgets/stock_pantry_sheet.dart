import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../cubit/pantry_cubit.dart';
import '../cubit/pantry_state.dart';

/// Interactive modal sheet to pick 20–30 core staples for "My Pantry".
class StockPantrySheet extends StatefulWidget {
  const StockPantrySheet({super.key});

  static Future<void> show(BuildContext context) {
    final cubit = context.read<PantryCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const StockPantrySheet(),
      ),
    );
  }

  @override
  State<StockPantrySheet> createState() => _StockPantrySheetState();
}

class _StockPantrySheetState extends State<StockPantrySheet> {
  final Set<String> _selectedIds = {};
  String _query = '';
  FoodCategory? _selectedCategory;
  bool _initialized = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocConsumer<PantryCubit, PantryState>(
      listener: (context, state) {
        if (!_initialized && state.allCatalogFoods.isNotEmpty) {
          _selectedIds.addAll(
            state.pantryFoods.map((f) => f.id),
          );
          _initialized = true;
        }
      },
      builder: (context, state) {
        if (!_initialized && state.allCatalogFoods.isNotEmpty) {
          _selectedIds.addAll(
            state.pantryFoods.map((f) => f.id),
          );
          _initialized = true;
        }

        final filtered = state.allCatalogFoods.where((food) {
          final matchesCategory =
              _selectedCategory == null || food.category == _selectedCategory;
          final matchesQuery = _query.isEmpty ||
              food.name.toLowerCase().contains(_query.toLowerCase().trim());
          return matchesCategory && matchesQuery;
        }).toList();

        return Container(
          height: MediaQuery.of(context).size.height * 0.88,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              // Drag Handle
              Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),

              // Title Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Stock Your Pantry',
                          style: TextStyle(
                            color: c.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Pick 20–30 core foods you eat regularly.',
                          style: TextStyle(
                            color: c.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.primarySoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${_selectedIds.length} Selected',
                        style: TextStyle(
                          color: c.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Search Input
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  onChanged: (val) => setState(() => _query = val),
                  style: TextStyle(color: c.textPrimary, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Search staple foods...',
                    hintStyle: TextStyle(color: c.textTertiary, fontSize: 14),
                    prefixIcon: Icon(Icons.search, color: c.textTertiary, size: 20),
                    filled: true,
                    fillColor: c.surfaceSunken,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              // Category Filter Bar
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _FilterChip(
                      label: 'All',
                      isSelected: _selectedCategory == null,
                      onTap: () => setState(() => _selectedCategory = null),
                      colors: c,
                    ),
                    ...FoodCategory.values.map((cat) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: _FilterChip(
                          label: '${cat.emoji} ${cat.label}',
                          isSelected: _selectedCategory == cat,
                          onTap: () => setState(() => _selectedCategory = cat),
                          colors: c,
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const Divider(height: 1),

              // Catalog List with Checkboxes
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          'No matching foods found.',
                          style: TextStyle(color: c.textTertiary, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        itemCount: filtered.length,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemBuilder: (context, index) {
                          final food = filtered[index];
                          final isSelected = _selectedIds.contains(food.id);

                          return InkWell(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                if (isSelected) {
                                  _selectedIds.remove(food.id);
                                } else {
                                  _selectedIds.add(food.id);
                                }
                              });
                            },
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              margin: const EdgeInsets.only(bottom: 6),
                              decoration: BoxDecoration(
                                color: isSelected ? c.primarySoft : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isSelected ? c.primary : c.border,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    food.category.emoji,
                                    style: const TextStyle(fontSize: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          food.name,
                                          style: TextStyle(
                                            color: c.textPrimary,
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          '${food.displayServing} · ${food.calories} kcal · '
                                          '${food.protein.toStringAsFixed(1)}g P · '
                                          '${food.carbs.toStringAsFixed(1)}g C · '
                                          '${food.fat.toStringAsFixed(1)}g F',
                                          style: TextStyle(
                                            color: c.textSecondary,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Checkbox(
                                    value: isSelected,
                                    activeColor: c.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (val) {
                                      HapticFeedback.selectionClick();
                                      setState(() {
                                        if (val == true) {
                                          _selectedIds.add(food.id);
                                        } else {
                                          _selectedIds.remove(food.id);
                                        }
                                      });
                                    },
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // Save Action Button
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.surfaceElevated,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: SafeArea(
                  top: false,
                  child: ElevatedButton(
                    onPressed: state.isSaving
                        ? null
                        : () async {
                            HapticFeedback.mediumImpact();
                            await context
                                .read<PantryCubit>()
                                .savePantrySelection(_selectedIds.toList());
                            if (context.mounted) Navigator.of(context).pop();
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.primary,
                      foregroundColor: c.onPrimary,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Save Pantry (${_selectedIds.length} Staples)',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.colors,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? colors.primary : colors.surfaceSunken,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? colors.onPrimary : colors.textSecondary,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
