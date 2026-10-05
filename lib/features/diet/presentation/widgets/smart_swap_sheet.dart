import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/food_category.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/models/food.dart';
import '../../domain/models/meal_log.dart';
import '../../domain/services/food_swap_service.dart';
import '../cubit/daily_diet_cubit.dart';
import '../cubit/pantry_cubit.dart';

/// Modal sheet offering equal-macro pantry food trades for a logged meal item.
class SmartSwapSheet extends StatelessWidget {
  const SmartSwapSheet({
    super.key,
    required this.log,
  });

  final MealLog log;

  static Future<void> show(BuildContext context, MealLog log) {
    final dailyCubit = context.read<DailyDietCubit>();
    final pantryCubit = context.read<PantryCubit>();

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: dailyCubit),
          BlocProvider.value(value: pantryCubit),
        ],
        child: SmartSwapSheet(log: log),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final pantryState = context.watch<PantryCubit>().state;
    final pantryFoods = pantryState.pantryFoods;

    // Find candidate food model for source log
    Food? sourceFood;
    if (log.foodId != null) {
      final matches = pantryFoods.where((f) => f.id == log.foodId);
      if (matches.isNotEmpty) sourceFood = matches.first;
    }

    // Fallback pseudo food if food was quick-logged or custom
    sourceFood ??= Food(
      id: log.id,
      name: log.foodName,
      category: log.protein >= 15 ? FoodCategory.protein : FoodCategory.dish,
      servingSize: log.amount,
      servingUnit: log.unit,
      calories: log.calories,
      protein: log.protein,
      carbs: log.carbs,
      fat: log.fat,
      createdAt: 0,
    );

    const swapService = FoodSwapService();
    final swapOptions = swapService.findSwaps(
      sourceFood: sourceFood,
      sourceAmount: log.amount,
      pantryFoods: pantryFoods,
    );

    return Container(
      height: MediaQuery.of(context).size.height * 0.72,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Drag Handle
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.swap_horiz_rounded, size: 24, color: c.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Swap "${log.foodName}"',
                          style: TextStyle(
                            color: c.textPrimary,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          '${log.displayAmount} · ${log.calories} kcal · ${log.protein.toStringAsFixed(1)}g Protein',
                          style: TextStyle(color: c.textSecondary, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Swap Alternatives List
            Expanded(
              child: swapOptions.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No comparable items found in your pantry. Stock more items in My Pantry to enable instant smart swaps.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: c.textSecondary, fontSize: 13.5),
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: swapOptions.length,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      itemBuilder: (context, index) {
                        final option = swapOptions[index];
                        final food = option.food;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: c.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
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
                                    Text(
                                      food.name,
                                      style: TextStyle(
                                        color: c.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'Take ${option.displayPortion} · ${option.calories} kcal · '
                                      '${option.protein.toStringAsFixed(1)}g P · '
                                      '${option.carbs.toStringAsFixed(1)}g C',
                                      style: TextStyle(
                                        color: c.textSecondary,
                                        fontSize: 11.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  context.read<DailyDietCubit>().swapFood(
                                        oldLog: log,
                                        newOption: option,
                                      );
                                  Navigator.of(context).pop();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: c.primarySoft,
                                  foregroundColor: c.primary,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: const Text(
                                  'Swap',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
