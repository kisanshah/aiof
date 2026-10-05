import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/models/meal_log.dart';
import '../cubit/daily_diet_cubit.dart';
import 'log_pantry_food_sheet.dart';
import 'smart_swap_sheet.dart';

/// Card representing a single meal slot on the daily timeline (Breakfast, Lunch, etc.).
class MealSlotCard extends StatelessWidget {
  const MealSlotCard({
    super.key,
    required this.mealType,
    required this.logs,
  });

  final MealType mealType;
  final List<MealLog> logs;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<DailyDietCubit>();

    final totalCal = logs.where((l) => l.isEaten).fold(0, (sum, l) => sum + l.calories);
    final totalProtein =
        logs.where((l) => l.isEaten).fold(0.0, (sum, l) => sum + l.protein);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(mealType.emoji, style: const TextStyle(fontSize: 20)),
                    const SizedBox(width: 8),
                    Text(
                      mealType.label,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (logs.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: c.surfaceSunken,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$totalCal kcal · ${totalProtein.toStringAsFixed(1)}g P',
                      style: TextStyle(
                        color: c.textSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Logged Food Items
          if (logs.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              child: Text(
                'No food logged yet for ${mealType.label.toLowerCase()}.',
                style: TextStyle(color: c.textTertiary, fontSize: 12.5),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: logs.length,
              separatorBuilder: (_, __) => Divider(height: 1, color: c.border.withAlpha(80)),
              itemBuilder: (context, index) {
                final log = logs[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      // Checkbox to mark eaten
                      IconButton(
                        icon: Icon(
                          log.isEaten ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                          color: log.isEaten ? c.primary : c.textTertiary,
                          size: 22,
                        ),
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          cubit.toggleEaten(log.id, !log.isEaten);
                        },
                      ),
                      const SizedBox(width: 4),

                      // Food title & portion
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              log.foodName,
                              style: TextStyle(
                                color: log.isEaten ? c.textPrimary : c.textTertiary,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                decoration: log.isEaten ? null : TextDecoration.lineThrough,
                              ),
                            ),
                            Text(
                              '${log.displayAmount} · ${log.calories} kcal · ${log.protein.toStringAsFixed(1)}g P',
                              style: TextStyle(
                                color: c.textSecondary,
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Swap action
                      IconButton(
                        icon: Icon(Icons.swap_horiz_rounded, color: c.primary, size: 20),
                        tooltip: 'Swap Food',
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          SmartSwapSheet.show(context, log);
                        },
                      ),

                      // Delete action
                      IconButton(
                        icon: Icon(Icons.close_rounded, color: c.textTertiary, size: 18),
                        tooltip: 'Remove',
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          cubit.deleteLog(log.id);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),

          const Divider(height: 1),

          // Bottom Action Buttons
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextButton.icon(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      LogPantryFoodSheet.show(context, mealType);
                    },
                    icon: Icon(Icons.add_rounded, size: 16, color: c.primary),
                    label: Text(
                      'Log from Pantry',
                      style: TextStyle(color: c.primary, fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                Container(width: 1, height: 20, color: c.border),
                Expanded(
                  child: TextButton.icon(
                    onPressed: () => _showQuickAddDialog(context, cubit, c),
                    icon: Icon(Icons.bolt_rounded, size: 16, color: c.textSecondary),
                    label: Text(
                      'Quick Add',
                      style: TextStyle(color: c.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickAddDialog(BuildContext context, DailyDietCubit cubit, AppColors c) {
    final nameController = TextEditingController(text: 'Quick Item');
    final calController = TextEditingController();
    final proteinController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          backgroundColor: c.surfaceElevated,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Quick Add to ${mealType.label}',
            style: TextStyle(color: c.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                style: TextStyle(color: c.textPrimary, fontSize: 14),
                decoration: InputDecoration(
                  labelText: 'Name / Note',
                  labelStyle: TextStyle(color: c.textTertiary),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: calController,
                      keyboardType: TextInputType.number,
                      style: TextStyle(color: c.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'Calories (kcal)',
                        labelStyle: TextStyle(color: c.textTertiary),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: proteinController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: TextStyle(color: c.textPrimary, fontSize: 14),
                      decoration: InputDecoration(
                        labelText: 'Protein (g)',
                        labelStyle: TextStyle(color: c.textTertiary),
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: Text('Cancel', style: TextStyle(color: c.textTertiary)),
            ),
            ElevatedButton(
              onPressed: () {
                final cal = int.tryParse(calController.text.trim()) ?? 0;
                final p = double.tryParse(proteinController.text.trim()) ?? 0.0;
                final name = nameController.text.trim().isEmpty ? 'Quick Item' : nameController.text.trim();

                cubit.logQuickEntry(
                  name: name,
                  mealType: mealType,
                  calories: cal,
                  protein: p,
                  carbs: 0.0,
                  fat: 0.0,
                );
                Navigator.of(dialogCtx).pop();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: c.primary,
                foregroundColor: c.onPrimary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }
}
