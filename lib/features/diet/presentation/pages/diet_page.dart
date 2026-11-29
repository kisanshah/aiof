import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/day_totals.dart';
import '../cubit/daily_diet_cubit.dart';
import '../cubit/diet_goal_cubit.dart';
import '../widgets/add_food_sheet.dart';
import '../widgets/goal_setup_view.dart';
import '../widgets/macro_line.dart';

/// The diet tab. Shows the goal screen until a target exists, then the day's
/// log against it.
@RoutePage()
class DietPage extends StatefulWidget {
  const DietPage({super.key});

  @override
  State<DietPage> createState() => _DietPageState();
}

class _DietPageState extends State<DietPage> {
  final DietGoalCubit _goalCubit = getIt<DietGoalCubit>();
  final DailyDietCubit _dayCubit = getIt<DailyDietCubit>();

  @override
  void initState() {
    super.initState();
    _goalCubit.load();
    _dayCubit.load();
  }

  @override
  void dispose() {
    _goalCubit.close();
    _dayCubit.close();
    super.dispose();
  }

  Future<void> _addFood() async {
    // Seeded from the last thing logged that day — a far better guess than the
    // clock, and visible in the sheet so it is one tap to change.
    final entries = _dayCubit.state.entries;
    final choice = await showAddFoodSheet(
      context,
      initialMeal:
          entries.isEmpty ? MealType.breakfast : entries.last.mealType,
    );
    if (choice == null) return;
    final food = choice.food;
    if (food != null) {
      await _dayCubit.logFood(
          food: food, servings: choice.servings, mealType: choice.mealType);
    } else {
      await _dayCubit.logEstimate(
        name: choice.estimateName!,
        calories: choice.estimateCalories!,
        mealType: choice.mealType,
      );
    }
  }

  /// The goal form always lives in a sheet — on the page it would greet a
  /// first-time user with a wall of inputs before they know what the tab does.
  Future<void> _openGoalSheet({DietGoalEntry? existing}) async {
    await showAppBottomSheet<void>(
      context,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.9,
        maxChildSize: 0.95,
        builder: (_, controller) => Column(
          children: [
            const SheetHandle(),
            SheetHeader(
              title: existing == null ? 'Set your goal' : 'Your target',
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            Expanded(
              child: GoalSetupView(
                existing: existing,
                onSaved: () => Navigator.of(sheetContext).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _goalCubit),
        BlocProvider.value(value: _dayCubit),
      ],
      child: BlocBuilder<DietGoalCubit, DietGoalState>(
        builder: (context, goalState) {
          // Waiting on the first read — showing the setup screen here would
          // flash it at someone who already has a target.
          if (!goalState.isLoaded) {
            return Scaffold(
              appBar: AppBar(title: const Text('Diet')),
              body: Center(child: CircularProgressIndicator(color: c.primary)),
            );
          }

          final goal = goalState.goal;
          if (goal == null) {
            return Scaffold(
              appBar: AppBar(title: const Text('Diet')),
              body: _NoGoalView(onSetGoal: _openGoalSheet),
            );
          }

          return Scaffold(
            appBar: AppBar(
              title: const Text('Diet'),
              actions: [
                IconButton(
                  tooltip: 'Your target',
                  icon: const Icon(HugeIcons.strokeRoundedTarget02),
                  onPressed: () => _openGoalSheet(existing: goal),
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: _addFood,
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              icon: const Icon(HugeIcons.strokeRoundedAdd01),
              label: const Text('Add food'),
            ),
            body: BlocBuilder<DailyDietCubit, DailyDietState>(
              builder: (context, state) => _DayView(state: state, goal: goal),
            ),
          );
        },
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView({required this.state, required this.goal});

  final DailyDietState state;
  final DietGoalEntry goal;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<DailyDietCubit>();
    final byMeal = state.byMeal;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screen, AppSpacing.sm, AppSpacing.screen, 96),
      physics: const BouncingScrollPhysics(),
      children: [
        _DayNavigator(state: state),
        const SizedBox(height: AppSpacing.lg),
        _CalorieSummary(totals: state.totals, goal: goal),
        const SizedBox(height: AppSpacing.xl),
        if (state.entries.isEmpty)
          _EmptyDay(onCopyYesterday: () async {
            final copied = await cubit.copyPreviousDay();
            if (!context.mounted) return;
            AppSnack.show(
              context,
              copied == 0
                  ? 'Nothing logged the day before'
                  : 'Copied $copied ${copied == 1 ? 'item' : 'items'}',
            );
          })
        else
          for (final meal in MealType.values)
            if (byMeal[meal]!.isNotEmpty) ...[
              _MealSection(meal: meal, entries: byMeal[meal]!),
              const SizedBox(height: AppSpacing.lg),
            ],
      ],
    );
  }
}

/// First open: say what the tab does, then one button. The form itself is a
/// sheet, so nothing is asked for until the user has opted in.
class _NoGoalView extends StatelessWidget {
  const _NoGoalView({required this.onSetGoal});

  final VoidCallback onSetGoal;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  EmptyState(
                    icon: HugeIcons.strokeRoundedTarget02,
                    title: 'Set a calorie goal',
                    message: 'Tell us whether you want to lose, hold or gain. '
                        'We work out your maintenance, then you pick the '
                        'number you actually want to eat.',
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onSetGoal,
                      child: const Text('Set your goal'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayNavigator extends StatelessWidget {
  const _DayNavigator({required this.state});

  final DailyDietState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<DailyDietCubit>();
    return Row(
      children: [
        IconButton(
          icon: const Icon(HugeIcons.strokeRoundedArrowLeft01),
          onPressed: cubit.previousDay,
        ),
        Expanded(
          child: Text(
            state.isToday ? 'Today' : DateFormat.MMMEd().format(state.day),
            textAlign: TextAlign.center,
            style: context.text.semibold16.copyWith(color: c.textPrimary),
          ),
        ),
        IconButton(
          icon: const Icon(HugeIcons.strokeRoundedArrowRight01),
          // There is no food to log in the future.
          onPressed: state.isToday ? null : cubit.nextDay,
        ),
      ],
    );
  }
}

class _CalorieSummary extends StatelessWidget {
  const _CalorieSummary({required this.totals, required this.goal});

  final DayTotals totals;
  final DietGoalEntry goal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final eaten = roundCalories(totals.calories);
    final remaining = totals.remainingOf(goal.targetCalories).round();
    final over = remaining < 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rXl,
        boxShadow: AppElevation.level1(c, dark: context.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text('$eaten',
                        style: context.text.numericXl
                            .copyWith(color: c.textPrimary)),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        '/ ${goal.targetCalories} kcal',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.regular14
                            .copyWith(color: c.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                over ? '${-remaining} over' : '$remaining left',
                style: context.text.semibold13
                    .copyWith(color: over ? c.warning : c.textSecondary),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          ClipRRect(
            borderRadius: AppRadii.rPill,
            child: LinearProgressIndicator(
              value: totals.progressToward(goal.targetCalories),
              minHeight: 8,
              backgroundColor: c.surfaceSunken,
              valueColor:
                  AlwaysStoppedAnimation(over ? c.warning : c.primary),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              _MacroBar(
                  label: 'Protein',
                  eaten: totals.protein,
                  target: goal.proteinGrams,
                  color: c.protein),
              const SizedBox(width: AppSpacing.md),
              _MacroBar(
                  label: 'Carbs',
                  eaten: totals.carbs,
                  target: goal.carbsGrams,
                  color: c.carbs),
              const SizedBox(width: AppSpacing.md),
              _MacroBar(
                  label: 'Fat',
                  eaten: totals.fat,
                  target: goal.fatGrams,
                  color: c.fat),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroBar extends StatelessWidget {
  const _MacroBar({
    required this.label,
    required this.eaten,
    required this.target,
    required this.color,
  });

  final String label;
  final double eaten;
  final int target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final value = target <= 0 ? 0.0 : (eaten / target).clamp(0.0, 1.0);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: context.text.medium12.copyWith(color: c.textSecondary)),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: AppRadii.rPill,
            child: LinearProgressIndicator(
              value: value,
              minHeight: 5,
              backgroundColor: c.surfaceSunken,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 4),
          Text('${eaten.round()} / $target g',
              style: context.text.regular13.copyWith(color: c.textTertiary)),
        ],
      ),
    );
  }
}

class _MealSection extends StatelessWidget {
  const _MealSection({required this.meal, required this.entries});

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
                    style:
                        context.text.numericMd.copyWith(color: c.textPrimary)),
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

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.onCopyYesterday});

  final VoidCallback onCopyYesterday;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: AppSpacing.xl),
        EmptyState(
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
///
/// The catalog is a table of home-style approximations — your dal is not the
/// one it was measured from, and a restaurant's is neither. Editing applies to
/// this entry alone: the food it came from is left as it is, which is the same
/// snapshot rule the workout log follows.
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
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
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
