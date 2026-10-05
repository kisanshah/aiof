import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../cubit/pantry_cubit.dart';

/// Interactive modal sheet to estimate meal portions quickly for dining out or home dishes.
class QuickEstimateSheet extends StatefulWidget {
  const QuickEstimateSheet({super.key});

  static Future<void> show(BuildContext context) {
    final cubit = context.read<PantryCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const QuickEstimateSheet(),
      ),
    );
  }

  @override
  State<QuickEstimateSheet> createState() => _QuickEstimateSheetState();
}

class _QuickEstimateSheetState extends State<QuickEstimateSheet> {
  int _selectedTier = 1; // 0: Light, 1: Medium, 2: Heavy

  int _calories = 650;
  double _protein = 35.0;
  double _carbs = 65.0;
  double _fat = 22.0;
  String _title = 'Dining Out (Medium Meal)';

  void _applyTier(int tier) {
    setState(() {
      _selectedTier = tier;
      if (tier == 0) {
        _title = 'Light Meal / Snack';
        _calories = 350;
        _protein = 20.0;
        _carbs = 35.0;
        _fat = 10.0;
      } else if (tier == 1) {
        _title = 'Standard Meal (Home / Casual)';
        _calories = 650;
        _protein = 35.0;
        _carbs = 65.0;
        _fat = 22.0;
      } else {
        _title = 'Heavy Feast / Restaurant';
        _calories = 1000;
        _protein = 45.0;
        _carbs = 105.0;
        _fat = 40.0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              Text(
                '⚡ Quick Portion Estimate',
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Eating out or enjoying family food? Estimate in 5 seconds.',
                style: TextStyle(color: c.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 18),

              // 3 Visual Tier Cards
              Row(
                children: [
                  Expanded(
                    child: _TierCard(
                      emoji: '🥗',
                      label: 'Light',
                      cal: '350 kcal',
                      protein: '20g P',
                      isSelected: _selectedTier == 0,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _applyTier(0);
                      },
                      colors: c,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TierCard(
                      emoji: '🍲',
                      label: 'Medium',
                      cal: '650 kcal',
                      protein: '35g P',
                      isSelected: _selectedTier == 1,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _applyTier(1);
                      },
                      colors: c,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TierCard(
                      emoji: '🍔',
                      label: 'Heavy',
                      cal: '1,000 kcal',
                      protein: '45g P',
                      isSelected: _selectedTier == 2,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _applyTier(2);
                      },
                      colors: c,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Fine-Tuning Steppers
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: c.surfaceSunken,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _StepperRow(
                      label: 'Calories',
                      valueStr: '$_calories kcal',
                      onMinus: () => setState(() => _calories = (_calories - 50).clamp(100, 3000)),
                      onPlus: () => setState(() => _calories = (_calories + 50).clamp(100, 3000)),
                      colors: c,
                    ),
                    const Divider(height: 16),
                    _StepperRow(
                      label: 'Protein',
                      valueStr: '${_protein.toInt()}g',
                      onMinus: () => setState(() => _protein = (_protein - 5).clamp(5, 200)),
                      onPlus: () => setState(() => _protein = (_protein + 5).clamp(5, 200)),
                      colors: c,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Save Action
              ElevatedButton(
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  context.read<PantryCubit>().createCustomFood(
                        name: _title,
                        category: FoodCategory.dish,
                        servingSize: 1,
                        servingUnit: 'portion',
                        calories: _calories,
                        protein: _protein,
                        carbs: _carbs,
                        fat: _fat,
                      );
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.primary,
                  foregroundColor: c.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Save $_title to Pantry',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  const _TierCard({
    required this.emoji,
    required this.label,
    required this.cal,
    required this.protein,
    required this.isSelected,
    required this.onTap,
    required this.colors,
  });

  final String emoji;
  final String label;
  final String cal;
  final String protein;
  final bool isSelected;
  final VoidCallback onTap;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? colors.primarySoft : colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? colors.primary : colors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? colors.textPrimary : colors.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            Text(
              cal,
              style: TextStyle(
                color: colors.textTertiary,
                fontSize: 11,
              ),
            ),
            Text(
              protein,
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.valueStr,
    required this.onMinus,
    required this.onPlus,
    required this.colors,
  });

  final String label;
  final String valueStr;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: colors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.remove_circle_outline, color: colors.primary, size: 22),
              onPressed: onMinus,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 80,
              child: Center(
                child: Text(
                  valueStr,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            IconButton(
              icon: Icon(Icons.add_circle_outline, color: colors.primary, size: 22),
              onPressed: onPlus,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ],
    );
  }
}
