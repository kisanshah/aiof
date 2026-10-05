import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/models/food.dart';
import '../cubit/daily_diet_cubit.dart';
import '../cubit/pantry_cubit.dart';
import '../cubit/pantry_state.dart';

/// Modal sheet to log an item from "My Pantry" directly into a specific meal slot.
class LogPantryFoodSheet extends StatefulWidget {
  const LogPantryFoodSheet({
    super.key,
    required this.mealType,
  });

  final MealType mealType;

  static Future<void> show(BuildContext context, MealType mealType) {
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
        child: LogPantryFoodSheet(mealType: mealType),
      ),
    );
  }

  @override
  State<LogPantryFoodSheet> createState() => _LogPantryFoodSheetState();
}

class _LogPantryFoodSheetState extends State<LogPantryFoodSheet> {
  Food? _selectedFood;
  late double _amount;
  final TextEditingController _amountController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _selectFood(Food food) {
    setState(() {
      _selectedFood = food;
      _amount = food.servingSize;
      _amountController.text =
          _amount == _amount.roundToDouble() ? _amount.toInt().toString() : _amount.toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.82,
      padding: EdgeInsets.only(bottom: bottomInset),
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Log to ${widget.mealType.emoji} ${widget.mealType.label}',
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Tap a staple from your pantry.',
                        style: TextStyle(color: c.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                  if (_selectedFood != null)
                    TextButton(
                      onPressed: () => setState(() => _selectedFood = null),
                      child: Text('Change Food', style: TextStyle(color: c.primary, fontSize: 13)),
                    ),
                ],
              ),
            ),
            const Divider(height: 1),

            // Body: Either portion adjuster or pantry list
            Expanded(
              child: _selectedFood != null
                  ? _buildPortionAdjuster(c)
                  : _buildPantryList(context, c),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPantryList(BuildContext context, AppColors c) {
    return BlocBuilder<PantryCubit, PantryState>(
      builder: (context, state) {
        final foods = state.pantryFoods;

        if (foods.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Your pantry is empty. Add staple foods to your pantry first.',
                textAlign: TextAlign.center,
                style: TextStyle(color: c.textSecondary, fontSize: 14),
              ),
            ),
          );
        }

        return ListView.builder(
          itemCount: foods.length,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          itemBuilder: (context, index) {
            final food = foods[index];
            return InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                _selectFood(food);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                margin: const EdgeInsets.only(bottom: 8),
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
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${food.displayServing} · ${food.calories} kcal · '
                            '${food.protein.toStringAsFixed(1)}g P · '
                            '${food.carbs.toStringAsFixed(1)}g C · '
                            '${food.fat.toStringAsFixed(1)}g F',
                            style: TextStyle(color: c.textSecondary, fontSize: 11.5),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.add_circle_outline, color: c.primary, size: 22),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPortionAdjuster(AppColors c) {
    final food = _selectedFood!;
    final cal = food.caloriesFor(_amount);
    final p = food.proteinFor(_amount);
    final carbs = food.carbsFor(_amount);
    final fat = food.fatFor(_amount);

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Selected Food Hero Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.borderStrong),
            ),
            child: Row(
              children: [
                Text(food.category.emoji, style: const TextStyle(fontSize: 32)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        food.name,
                        style: TextStyle(
                          color: c.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Standard serving: ${food.displayServing}',
                        style: TextStyle(color: c.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Portion Stepper Input
          Text(
            'Serving Amount (${food.servingUnit})',
            style: TextStyle(color: c.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: _amount > 0.5
                      ? () {
                          HapticFeedback.selectionClick();
                          setState(() {
                            _amount = (_amount - (food.servingSize <= 5 ? 1 : 10)).clamp(0.5, 2000);
                            _amountController.text = _amount == _amount.roundToDouble()
                                ? _amount.toInt().toString()
                                : _amount.toStringAsFixed(1);
                          });
                        }
                      : null,
                  icon: Icon(Icons.remove_circle_outline, color: c.primary, size: 28),
                ),
                SizedBox(
                  width: 110,
                  child: TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                    ),
                    decoration: const InputDecoration(border: InputBorder.none),
                    onChanged: (val) {
                      final parsed = double.tryParse(val);
                      if (parsed != null && parsed > 0) {
                        setState(() => _amount = parsed);
                      }
                    },
                  ),
                ),
                IconButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _amount = (_amount + (food.servingSize <= 5 ? 1 : 10)).clamp(0.5, 2000);
                      _amountController.text = _amount == _amount.roundToDouble()
                          ? _amount.toInt().toString()
                          : _amount.toStringAsFixed(1);
                    });
                  },
                  icon: Icon(Icons.add_circle_outline, color: c.primary, size: 28),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Scaled Nutritional Breakdown
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('CALORIES', style: TextStyle(color: c.textTertiary, fontSize: 11, fontWeight: FontWeight.bold)),
                    Text(
                      '$cal kcal',
                      style: TextStyle(color: c.primary, fontSize: 18, fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MacroCol(label: 'Protein', value: '${p.toStringAsFixed(1)}g', color: const Color(0xFF38B000), colors: c),
                    _MacroCol(label: 'Carbs', value: '${carbs.toStringAsFixed(1)}g', color: const Color(0xFFFFB703), colors: c),
                    _MacroCol(label: 'Fat', value: '${fat.toStringAsFixed(1)}g', color: const Color(0xFFFB8500), colors: c),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),

          // Add to Meal CTA
          ElevatedButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              context.read<DailyDietCubit>().logFood(
                    food: food,
                    mealType: widget.mealType,
                    amount: _amount,
                  );
              Navigator.of(context).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: Text(
              'Add to ${widget.mealType.label}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _MacroCol extends StatelessWidget {
  const _MacroCol({
    required this.label,
    required this.value,
    required this.color,
    required this.colors,
  });

  final String label;
  final String value;
  final Color color;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label, style: TextStyle(color: colors.textSecondary, fontSize: 11)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
