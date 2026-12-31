import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/day_totals.dart';
import 'macro_line.dart';
import 'unit_toggle.dart';

/// A typed amount in grams or millilitres, with quick jumps to the portions
/// people actually serve.
class MeasuredInput extends StatelessWidget {
  const MeasuredInput({
    super.key,
    required this.unit,
    required this.controller,
    required this.amount,
    required this.inPortions,
    required this.onChanged,
    required this.onUnitChanged,
    this.portionLabel,
    this.portionGrams,
  });

  final String unit;
  final TextEditingController controller;

  /// Always in the base unit, whatever the field is showing.
  final double amount;
  final bool inPortions;

  /// Reports the number as typed, in the selected unit.
  final ValueChanged<double> onChanged;
  final ValueChanged<bool> onUnitChanged;

  /// The food's own portion, where it has one — a scoop, a tsp, a glass.
  final String? portionLabel;
  final double? portionGrams;

  void _set(double valueInSelectedUnit) {
    controller.text = valueInSelectedUnit == valueInSelectedUnit.roundToDouble()
        ? valueInSelectedUnit.round().toString()
        : valueInSelectedUnit.toStringAsFixed(1);
    onChanged(valueInSelectedUnit);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final portion = portionGrams;
    final label = portionLabel;
    final hasPortion = portion != null && portion > 0 && label != null;
    final showingPortions = hasPortion && inPortions;

    // Quick values in whichever unit is selected — scoops are counted, grams
    // are not.
    final chips = showingPortions
        ? const [1.0, 2.0, 3.0]
        : const [50.0, 100.0, 150.0, 200.0];

    return Column(
      children: [
        if (hasPortion)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: UnitToggle(
              options: [label, unit],
              selectedIndex: inPortions ? 0 : 1,
              onChanged: (i) => onUnitChanged(i == 0),
            ),
          ),
        SizedBox(
          width: 180,
          child: TextField(
            controller: controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
            ],
            style: context.text.numericXl.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              suffixText: showingPortions ? label : unit,
            ),
            onChanged: (value) => onChanged(double.tryParse(value) ?? 0),
          ),
        ),
        if (hasPortion) ...[
          const SizedBox(height: AppSpacing.xs),
          // The other unit, always in view: whichever way you log, you can see
          // what it comes to.
          Text(
            showingPortions
                ? '= ${amount.round()} $unit'
                : _portionHint(amount, portion, label),
            style: context.text.medium12.copyWith(color: c.textTertiary),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.center,
          children: [
            for (final value in chips)
              GestureDetector(
                onTap: () => _set(value),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: c.surfaceSunken,
                    borderRadius: AppRadii.rPill,
                  ),
                  child: Text(
                    '${value.round()} ${showingPortions ? label : unit}',
                    style: context.text.semibold13
                        .copyWith(color: c.textSecondary),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Translates a typed amount back into the food's own portion, so the
  /// relationship between "30 g" and "a scoop" stays visible either way.
  static String _portionHint(double amount, double portion, String label) {
    if (amount <= 0) return '1 $label = ${portion.round()} g';
    final count = amount / portion;
    final rounded = (count * 2).round() / 2;
    if ((count - rounded).abs() > 0.05 || rounded == 0) {
      return '1 $label = ${portion.round()} g';
    }
    final text = rounded == rounded.roundToDouble()
        ? rounded.round().toString()
        : rounded.toStringAsFixed(1);
    return '= $text $label';
  }
}

/// Which meal the entry belongs to. Shown on the way in rather than inferred:
/// the time of day says nothing about when the food was eaten.
class MealPicker extends StatelessWidget {
  const MealPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final MealType selected;
  final ValueChanged<MealType> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('MEAL',
            style: context.text.overline.copyWith(color: c.textTertiary)),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final meal in MealType.values)
              GestureDetector(
                onTap: () => onChanged(meal),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: meal == selected ? c.primary : c.surfaceSunken,
                    borderRadius: AppRadii.rPill,
                  ),
                  child: Text(
                    meal.label,
                    style: context.text.semibold13.copyWith(
                      color:
                          meal == selected ? c.onPrimary : c.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// "per 100 g · 1 scoop = 30 g" — the conversion is worth showing in the list,
/// because it is what makes the number on the right usable.
String _rowSubtitle(FoodEntry food) {
  final buffer = StringBuffer();
  buffer.write(isMeasuredUnit(food.servingLabel)
      ? 'per ${kWeighedServing.round()} ${food.servingLabel}'
      : 'per piece');
  final label = food.portionLabel;
  final grams = food.portionGrams;
  if (label != null && grams != null) {
    buffer.write(' · 1 $label = ${grams.round()} ${food.servingLabel}');
  }
  if (food.isCustom) buffer.write(' · yours');
  return buffer.toString();
}

class FoodRow extends StatelessWidget {
  const FoodRow({super.key, required this.food, required this.onTap});

  final FoodEntry food;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.rMd,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(food.name,
                      style: context.text.semibold16
                          .copyWith(color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    _rowSubtitle(food),
                    style: context.text.regular13
                        .copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: 3),
                  MacroLine(
                    protein: food.protein,
                    carbs: food.carbs,
                    fat: food.fat,
                    compact: true,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${roundCalories(food.calories)}',
                    style:
                        context.text.numericMd.copyWith(color: c.textPrimary)),
                Text('kcal',
                    style:
                        context.text.medium10.copyWith(color: c.textTertiary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class StepButton extends StatelessWidget {
  const StepButton({super.key, required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onTap != null;
    return InkResponse(
      onTap: onTap,
      radius: 32,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: enabled ? c.borderStrong : c.border),
        ),
        child: Icon(icon,
            size: 22, color: enabled ? c.textPrimary : c.textTertiary),
      ),
    );
  }
}

class MacroReadout extends StatelessWidget {
  const MacroReadout({
    super.key,
    required this.label,
    required this.grams,
    required this.color,
  });

  final String label;
  final double grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text('$label ${grams.round()} g',
              style: context.text.medium12.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}
