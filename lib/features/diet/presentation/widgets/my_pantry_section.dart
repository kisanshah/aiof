import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../cubit/pantry_cubit.dart';
import '../cubit/pantry_state.dart';
import 'create_custom_food_sheet.dart';
import 'quick_estimate_sheet.dart';
import 'stock_pantry_sheet.dart';

/// The "My Pantry" (20–30 Staples) dashboard section.
class MyPantrySection extends StatelessWidget {
  const MyPantrySection({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocBuilder<PantryCubit, PantryState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final pantryFoods = state.filteredPantryFoods;
        final totalCount = state.pantryFoods.length;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      '⭐ My Pantry',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: c.surfaceElevated,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: c.border),
                      ),
                      child: Text(
                        '$totalCount staples',
                        style: TextStyle(
                          color: c.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    StockPantrySheet.show(context);
                  },
                  icon: Icon(Icons.tune_rounded, size: 16, color: c.primary),
                  label: Text(
                    'Stock / Edit',
                    style: TextStyle(
                      color: c.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Horizontal Category Filter
            if (totalCount > 0) ...[
              SizedBox(
                height: 34,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _PantryCategoryChip(
                      label: 'All (${state.pantryFoods.length})',
                      isSelected: state.selectedCategory == null,
                      onTap: () => context.read<PantryCubit>().selectCategory(null),
                      colors: c,
                    ),
                    ...FoodCategory.values.map((cat) {
                      final count = state.pantryFoods.where((f) => f.category == cat).length;
                      if (count == 0) return const SizedBox.shrink();

                      return Padding(
                        padding: const EdgeInsets.only(left: 6),
                        child: _PantryCategoryChip(
                          label: '${cat.emoji} ${cat.label} ($count)',
                          isSelected: state.selectedCategory == cat,
                          onTap: () => context.read<PantryCubit>().selectCategory(cat),
                          colors: c,
                        ),
                      );
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],

            // Pantry Items or Empty State
            if (totalCount == 0)
              _EmptyPantryCard(
                onStock: () => StockPantrySheet.show(context),
                colors: c,
              )
            else if (pantryFoods.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    'No items in this category yet.',
                    style: TextStyle(color: c.textTertiary, fontSize: 13),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: pantryFoods.length,
                itemBuilder: (context, index) {
                  final food = pantryFoods[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.border),
                    ),
                    child: Row(
                      children: [
                        Text(food.category.emoji, style: const TextStyle(fontSize: 22)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      food.name,
                                      style: TextStyle(
                                        color: c.textPrimary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                  if (food.isCustom) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: c.primarySoft,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'Custom',
                                        style: TextStyle(
                                          color: c.primary,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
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
                        IconButton(
                          icon: Icon(
                            Icons.star_rounded,
                            color: c.primary,
                            size: 22,
                          ),
                          tooltip: 'Remove from Pantry',
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.read<PantryCubit>().togglePantry(food.id, false);
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),

            const SizedBox(height: 12),

            // Action Buttons: Add Custom Dish & Quick Estimate
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      CreateCustomFoodSheet.show(context);
                    },
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('Add Dish / Recipe'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.textPrimary,
                      side: BorderSide(color: c.borderStrong),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      QuickEstimateSheet.show(context);
                    },
                    icon: const Icon(Icons.bolt_rounded, size: 17),
                    label: const Text('Quick Estimate'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: c.primary,
                      side: BorderSide(color: c.primary.withAlpha(120)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _EmptyPantryCard extends StatelessWidget {
  const _EmptyPantryCard({required this.onStock, required this.colors});

  final VoidCallback onStock;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(Icons.kitchen_outlined, size: 36, color: colors.primary),
          const SizedBox(height: 10),
          Text(
            'Your Pantry is Empty',
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Stock your personal 20–30 core foods so daily tracking takes just 3 seconds with zero typing.',
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.textSecondary, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            onPressed: onStock,
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.primary,
              foregroundColor: colors.onPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
            child: const Text('Stock Your Pantry Now'),
          ),
        ],
      ),
    );
  }
}

class _PantryCategoryChip extends StatelessWidget {
  const _PantryCategoryChip({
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
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? colors.primarySoft : colors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? colors.primary : colors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? colors.primary : colors.textSecondary,
              fontSize: 11.5,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
