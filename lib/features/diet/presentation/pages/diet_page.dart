import 'package:auto_route/auto_route.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../cubit/daily_diet_cubit.dart';
import '../cubit/diet_goal_cubit.dart';
import '../widgets/add_food_sheet.dart';
import '../widgets/diet_day_summary.dart';
import '../widgets/diet_meal_section.dart';
import '../widgets/goal_setup_view.dart';

/// The diet tab. Shows the goal screen until a target exists, then the day's
/// log against it.
@RoutePage()
class DietPage extends StatelessWidget {
  const DietPage({super.key});

  Future<void> _addFood(BuildContext context) async {
    final dayCubit = context.read<DailyDietCubit>();
    // Seeded from the last thing logged that day — a far better guess than the
    // clock, and visible in the sheet so it is one tap to change.
    final entries = dayCubit.state.entries;
    final choice = await showAddFoodSheet(
      context,
      initialMeal:
          entries.isEmpty ? MealType.breakfast : entries.last.mealType,
    );
    if (choice == null) return;
    final food = choice.food;
    if (food != null) {
      await dayCubit.logFood(
        food: food,
        servings: choice.servings,
        mealType: choice.mealType,
      );
      return;
    }
    await dayCubit.logEstimate(
      name: choice.estimateName!,
      calories: choice.estimateCalories!,
      mealType: choice.mealType,
    );
  }

  Future<void> _openGoalSheet(
    BuildContext context, {
    DietGoalEntry? existing,
  }) {
    final goalCubit = context.read<DietGoalCubit>();
    return showAppBottomSheet<void>(
      context,
      isScrollControlled: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * 0.88,
        child: Column(
          children: [
            const SheetHandle(),
            SheetHeader(
              title: existing == null ? 'Set your goal' : 'Your target',
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            Expanded(
              child: BlocProvider.value(
                value: goalCubit,
                child: GoalSetupView(
                  existing: existing,
                  onSaved: () => Navigator.of(sheetContext).pop(),
                ),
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
        BlocProvider(create: (_) => getIt<DietGoalCubit>()..load()),
        BlocProvider(create: (_) => getIt<DailyDietCubit>()..load()),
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
              body: _NoGoalView(onSetGoal: () => _openGoalSheet(context)),
            );
          }

          return Scaffold(
            appBar: AppBar(
              title: const Text('Diet'),
              actions: [
                IconButton(
                  tooltip: 'Your target',
                  icon: const Icon(HugeIcons.strokeRoundedTarget02),
                  onPressed: () => _openGoalSheet(context, existing: goal),
                ),
              ],
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () => _addFood(context),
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
        DietDayNavigator(state: state),
        const SizedBox(height: AppSpacing.lg),
        DietCalorieSummary(totals: state.totals, goal: goal),
        const SizedBox(height: AppSpacing.xl),
        if (state.entries.isEmpty)
          DietEmptyDay(onCopyYesterday: () async {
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
              DietMealSection(meal: meal, entries: byMeal[meal]!),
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
                  const EmptyState(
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
