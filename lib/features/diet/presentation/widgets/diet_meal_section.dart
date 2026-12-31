import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/day_totals.dart';
import '../cubit/daily_diet_cubit.dart';
import 'macro_line.dart';

/// Meal group header + logged food rows for one meal type.
class DietMealSection extends StatelessWidget {
  const DietMealSection({
    super.key,
    required this.meal,
    required this.entries,
  });

  final MealType meal;
  final List<MealLogEntry> entries;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final calories =
        roundCalories(entries.fold<double>(0, (sum, e) => sum + e.calories));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(meal.label.toUpperCase(),
                  style:
                      context.text.overline.copyWith(color: c.textTertiary)),
            ),
            Text('$calories kcal',
                style:
                    context.text.medium12.copyWith(color: c.textSecondary)),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final entry in entries) _EntryRow(entry: entry),
      ],
    );
  }
}

/// Empty-day placeholder with a "Same as yesterday" shortcut.
class DietEmptyDay extends StatelessWidget {
  const DietEmptyDay({super.key, required this.onCopyYesterday});

  final VoidCallback onCopyYesterday;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: AppSpacing.xl),
        const EmptyState(
          icon: HugeIcons.strokeRoundedRiceBowl01,
          title: 'Nothing logged yet',
          message: 'Add what you ate — eggs, chapati, a bowl of dal. '
              'Everything is counted in servings, not grams.',
        ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: onCopyYesterday,
          icon: const Icon(HugeIcons.strokeRoundedCopy01, size: 18),
          label: const Text('Same as yesterday'),
        ),
      ],
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry});

  final MealLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<DailyDietCubit>();

    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.only(right: AppSpacing.xl),
        decoration: BoxDecoration(
          color: c.danger.withValues(alpha: 0.12),
          borderRadius: AppRadii.rMd,
        ),
        child: Icon(HugeIcons.strokeRoundedDelete02, size: 20, color: c.danger),
      ),
      onDismissed: (_) => cubit.remove(entry.id),
      // Swiping is not discoverable on its own, so tapping opens the same
      // actions explicitly.
      child: InkWell(
        onTap: () => _showEntryActions(context, cubit, entry),
        borderRadius: AppRadii.rMd,
        child: Container(
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: AppRadii.rMd,
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.foodName,
                        style: context.text.semibold16
                            .copyWith(color: c.textPrimary)),
                    const SizedBox(height: 2),
                    Text(
                      formatAmount(entry.servings, entry.servingLabel),
                      style: context.text.regular13
                          .copyWith(color: c.textSecondary),
                    ),
                    const SizedBox(height: 3),
                    MacroLine(
                      protein: entry.protein,
                      carbs: entry.carbs,
                      fat: entry.fat,
                      compact: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${roundCalories(entry.calories)}',
                      style: context.text.numericMd
                          .copyWith(color: c.textPrimary)),
                  Text('kcal',
                      style: context.text.medium10
                          .copyWith(color: c.textTertiary)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Edit or remove something already logged.
///
/// Swipe-to-delete alone leaves no visible way to fix a mistake, so the same
/// actions live behind a tap on the row.
Future<void> _showEntryActions(
  BuildContext context,
  DailyDietCubit cubit,
  MealLogEntry entry,
) {
  var servings = entry.servings;
  // Weighed foods move in 25 g bites; counted ones in half pieces.
  final step = isMeasuredUnit(entry.servingLabel) ? 0.25 : 0.5;
  return showAppBottomSheet<void>(
    context,
    isScrollControlled: false,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) {
        final c = sheetContext.colors;
        final perServing =
            entry.servings == 0 ? 0.0 : entry.calories / entry.servings;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              SheetHeader(
                title: entry.foodName,
                subtitle: '${entry.mealType.label} · '
                    '${roundCalories(perServing)} kcal per '
                    '${formatAmount(1, entry.servingLabel)}',
                onClose: () => Navigator.of(sheetContext).pop(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton.outlined(
                          icon: const Icon(HugeIcons.strokeRoundedMinusSign),
                          onPressed: servings > step
                              ? () => setSheetState(() => servings -= step)
                              : null,
                        ),
                        SizedBox(
                          width: 150,
                          child: Text(
                            formatAmount(servings, entry.servingLabel),
                            textAlign: TextAlign.center,
                            style: sheetContext.text.numericXl
                                .copyWith(color: c.textPrimary),
                          ),
                        ),
                        IconButton.outlined(
                          icon: const Icon(HugeIcons.strokeRoundedAdd01),
                          onPressed: () =>
                              setSheetState(() => servings += step),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${roundCalories(perServing * servings)} kcal',
                      style: sheetContext.text.medium12
                          .copyWith(color: c.textTertiary),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // Scales with the stepper, so the trade-off of changing
                    // the amount is visible before saving.
                    MacroLine(
                      protein: entry.servings == 0
                          ? 0
                          : entry.protein / entry.servings * servings,
                      carbs: entry.servings == 0
                          ? 0
                          : entry.carbs / entry.servings * servings,
                      fat: entry.servings == 0
                          ? 0
                          : entry.fat / entry.servings * servings,
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          await cubit.updateServings(entry, servings);
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                        child: const Text('Save'),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        icon: const Icon(HugeIcons.strokeRoundedEdit02,
                            size: 18),
                        label: const Text('Edit macros'),
                        onPressed: () async {
                          Navigator.of(sheetContext).pop();
                          await _showMacroEditor(context, cubit, entry);
                        },
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton.icon(
                        style:
                            TextButton.styleFrom(foregroundColor: c.danger),
                        icon: const Icon(HugeIcons.strokeRoundedDelete02,
                            size: 18),
                        label: const Text('Delete'),
                        onPressed: () async {
                          await cubit.remove(entry.id);
                          if (sheetContext.mounted) {
                            Navigator.of(sheetContext).pop();
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Corrects an entry's numbers by hand.
Future<void> _showMacroEditor(
  BuildContext context,
  DailyDietCubit cubit,
  MealLogEntry entry,
) async {
  final calories =
      TextEditingController(text: roundCalories(entry.calories).toString());
  final protein = TextEditingController(text: entry.protein.round().toString());
  final carbs = TextEditingController(text: entry.carbs.round().toString());
  final fat = TextEditingController(text: entry.fat.round().toString());

  await showAppBottomSheet<void>(
    context,
    isScrollControlled: true,
    builder: (sheetContext) {
      final c = sheetContext.colors;
      return Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            SheetHeader(
              title: 'Edit macros',
              subtitle: '${entry.foodName} · '
                  '${formatAmount(entry.servings, entry.servingLabel)}',
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
              child: Column(
                children: [
                  _MacroField(
                      label: 'Calories',
                      suffix: 'kcal',
                      controller: calories,
                      color: c.textPrimary),
                  const SizedBox(height: AppSpacing.md),
                  _MacroField(
                      label: 'Protein',
                      suffix: 'g',
                      controller: protein,
                      color: c.protein),
                  const SizedBox(height: AppSpacing.md),
                  _MacroField(
                      label: 'Carbs',
                      suffix: 'g',
                      controller: carbs,
                      color: c.carbs),
                  const SizedBox(height: AppSpacing.md),
                  _MacroField(
                      label: 'Fat', suffix: 'g', controller: fat, color: c.fat),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        await cubit.updateMacros(
                          entry,
                          calories:
                              double.tryParse(calories.text) ?? entry.calories,
                          protein:
                              double.tryParse(protein.text) ?? entry.protein,
                          carbs: double.tryParse(carbs.text) ?? entry.carbs,
                          fat: double.tryParse(fat.text) ?? entry.fat,
                        );
                        if (sheetContext.mounted) {
                          Navigator.of(sheetContext).pop();
                        }
                      },
                      child: const Text('Save'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  for (final controller in [calories, protein, carbs, fat]) {
    controller.dispose();
  }
}

class _MacroField extends StatelessWidget {
  const _MacroField({
    required this.label,
    required this.suffix,
    required this.controller,
    required this.color,
  });

  final String label;
  final String suffix;
  final TextEditingController controller;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: AppSpacing.md),
        SizedBox(
          width: 86,
          child: Text(label,
              style: context.text.regular14
                  .copyWith(color: context.colors.textSecondary)),
        ),
        Expanded(
          child: TextField(
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.end,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
            ],
            decoration: InputDecoration(suffixText: suffix),
          ),
        ),
      ],
    );
  }
}
