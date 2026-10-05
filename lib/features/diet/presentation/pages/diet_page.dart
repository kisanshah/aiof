import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../cubit/daily_diet_cubit.dart';
import '../cubit/daily_diet_state.dart';
import '../cubit/diet_goal_cubit.dart';
import '../cubit/diet_goal_state.dart';
import '../cubit/pantry_cubit.dart';
import '../widgets/day_navigation_bar.dart';
import '../widgets/diet_goal_setup_view.dart';
import '../widgets/meal_slot_card.dart';
import '../widgets/my_pantry_section.dart';
import '../widgets/smart_rebalance_banner.dart';
import '../widgets/water_tracker_card.dart';
import '../widgets/weekly_adherence_card.dart';
import '../widgets/workout_nutrition_banner.dart';

/// The root Diet feature page hosted on the primary navigation shell.
/// Automatically gates users who haven't set up nutritional goals yet.
@RoutePage()
class DietPage extends StatelessWidget {
  const DietPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<DietGoalCubit>()),
        BlocProvider(create: (_) => getIt<PantryCubit>()),
        BlocProvider(create: (_) => getIt<DailyDietCubit>()),
      ],
      child: const _DietPageScaffold(),
    );
  }
}

class _DietPageScaffold extends StatefulWidget {
  const _DietPageScaffold();

  @override
  State<_DietPageScaffold> createState() => _DietPageScaffoldState();
}

class _DietPageScaffoldState extends State<_DietPageScaffold> {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocBuilder<DietGoalCubit, DietGoalState>(
      builder: (context, goalState) {
        if (goalState.isLoading) {
          return Scaffold(
            backgroundColor: c.background,
            body: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // Gate: If no active goal has been set yet, show the setup flow.
        if (!goalState.hasGoal) {
          return const DietGoalSetupView();
        }

        final goal = goalState.activeGoal!;

        return BlocBuilder<DailyDietCubit, DailyDietState>(
          builder: (context, dailyState) {
            // Trigger 7-day adherence fetch if not loaded or when logs change
            if (dailyState.weeklyAdherence == null) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                context.read<DailyDietCubit>().loadWeeklyAdherence(
                      targetCalories: goal.targetCalories,
                      targetProtein: goal.proteinGrams,
                    );
              });
            }

            final todayStr = DateFormat('EEE, MMM d').format(dailyState.selectedDate);
            final rebalance = dailyState.calculateRebalance(
              targetCalories: goal.targetCalories,
              targetProtein: goal.proteinGrams,
            );

            return Scaffold(
              backgroundColor: c.background,
              appBar: AppBar(
                backgroundColor: c.background,
                elevation: 0,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Diet & Fuel',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      dailyState.isToday ? 'Today · $todayStr' : todayStr,
                      style: TextStyle(
                        color: c.textTertiary,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    tooltip: 'Edit Nutritional Goals',
                    icon: Icon(Icons.tune_rounded, color: c.textSecondary),
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => BlocProvider.value(
                            value: context.read<DietGoalCubit>(),
                            child: const DietGoalSetupView(isEditing: true),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
              body: RefreshIndicator(
                onRefresh: () async {
                  context.read<DailyDietCubit>().setDate(dailyState.selectedDate);
                  await context.read<DailyDietCubit>().loadWeeklyAdherence(
                        targetCalories: goal.targetCalories,
                        targetProtein: goal.proteinGrams,
                      );
                },
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top Intake Fuel Gauge (Target - Consumed = Remaining)
                      _IntakeSummaryCard(goal: goal, dailyState: dailyState),
                      const SizedBox(height: 14),

                      // Day Switcher (< Today, Oct 5 >)
                      const DayNavigationBar(),

                      // Phase 5: Workout-Aware Nutrition Banner (Pre/Post workout fueling)
                      if (dailyState.completedWorkoutToday != null)
                        WorkoutNutritionBanner(
                          workout: dailyState.completedWorkoutToday!,
                          isPostWorkoutWindow: dailyState.isPostWorkoutWindowActive,
                        ),

                      // Phase 4: Smart Rebalance Banner (Adaptive Coaching)
                      if (dailyState.logs.isNotEmpty)
                        SmartRebalanceBanner(rebalance: rebalance),

                      // Goal Badge & Strategy Info
                      _GoalStrategyBanner(goal: goal),
                      const SizedBox(height: 18),

                      // Phase 3: Meal Slots (Breakfast, Lunch, Snacks, Dinner)
                      MealSlotCard(
                        mealType: MealType.breakfast,
                        logs: dailyState.logsFor(MealType.breakfast),
                      ),
                      MealSlotCard(
                        mealType: MealType.lunch,
                        logs: dailyState.logsFor(MealType.lunch),
                      ),
                      MealSlotCard(
                        mealType: MealType.snack,
                        logs: dailyState.logsFor(MealType.snack),
                      ),
                      MealSlotCard(
                        mealType: MealType.dinner,
                        logs: dailyState.logsFor(MealType.dinner),
                      ),
                      const SizedBox(height: 16),

                      // Phase 5: Hydration Tracker
                      WaterTrackerCard(waterMl: dailyState.waterMl),

                      // Phase 4: Weekly Adherence & Calorie Bank
                      if (dailyState.weeklyAdherence != null)
                        WeeklyAdherenceCard(adherence: dailyState.weeklyAdherence!),

                      // Phase 2: My Pantry (20-30 Staples Engine)
                      const MyPantrySection(),
                      const SizedBox(height: 24),

                      // Phase 4 Complete Info Card
                      _AllPhasesCompleteCard(
                        onEditGoal: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => BlocProvider.value(
                                value: context.read<DietGoalCubit>(),
                                child: const DietGoalSetupView(isEditing: true),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 100), // padding for bottom nav
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _IntakeSummaryCard extends StatelessWidget {
  const _IntakeSummaryCard({
    required this.goal,
    required this.dailyState,
  });

  final dynamic goal;
  final DailyDietState dailyState;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final targetCalories = goal.targetCalories as int;
    final consumedCalories = dailyState.consumedCalories;
    final remainingCalories = (targetCalories - consumedCalories).clamp(0, targetCalories * 3);

    final targetP = goal.proteinGrams as int;
    final targetC = goal.carbsGrams as int;
    final targetF = goal.fatGrams as int;

    final consumedP = dailyState.consumedProtein.round();
    final consumedC = dailyState.consumedCarbs.round();
    final consumedF = dailyState.consumedFat.round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'CALORIES REMAINING',
                style: TextStyle(
                  color: c.textTertiary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'TARGET: $targetCalories · EATEN: $consumedCalories',
                  style: TextStyle(
                    color: c.primary,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '$remainingCalories',
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 44,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -1.5,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'kcal',
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Linear Progress Gauge
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: targetCalories == 0
                  ? 0.0
                  : (consumedCalories / targetCalories).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: c.surfaceSunken,
              valueColor: AlwaysStoppedAnimation<Color>(
                consumedCalories > targetCalories ? c.warning : c.primary,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Macro Split Bars
          Row(
            children: [
              Expanded(
                child: _MacroProgressItem(
                  label: 'Protein',
                  currentGrams: consumedP,
                  targetGrams: targetP,
                  color: const Color(0xFF38B000),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MacroProgressItem(
                  label: 'Carbs',
                  currentGrams: consumedC,
                  targetGrams: targetC,
                  color: const Color(0xFFFFB703),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MacroProgressItem(
                  label: 'Fats',
                  currentGrams: consumedF,
                  targetGrams: targetF,
                  color: const Color(0xFFFB8500),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MacroProgressItem extends StatelessWidget {
  const _MacroProgressItem({
    required this.label,
    required this.currentGrams,
    required this.targetGrams,
    required this.color,
  });

  final String label;
  final int currentGrams;
  final int targetGrams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final progress = targetGrams == 0 ? 0.0 : (currentGrams / targetGrams).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${targetGrams}g',
                style: TextStyle(
                  color: c.textTertiary,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 4,
              backgroundColor: c.border,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '$currentGrams / ${targetGrams}g',
            style: TextStyle(
              color: c.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoalStrategyBanner extends StatelessWidget {
  const _GoalStrategyBanner({required this.goal});

  final dynamic goal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final goalType = goal.goalType;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              HugeIcons.strokeRoundedTarget02,
              color: c.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Current Target: ${goalType.label}',
                  style: TextStyle(
                    color: c.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  goalType.subtitle,
                  style: TextStyle(
                    color: c.textSecondary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AllPhasesCompleteCard extends StatelessWidget {
  const _AllPhasesCompleteCard({required this.onEditGoal});

  final VoidCallback onEditGoal;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [c.surfaceElevated, c.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.verified_rounded, color: const Color(0xFF2BB57E), size: 22),
              const SizedBox(width: 8),
              Text(
                'Complete Diet Engine Active',
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Your complete nutrition system is fully functional offline: Smart Targets, My Pantry (20-30 staples), '
            '1-Tap Meal Logging, Dynamic Auto-Rebalancing, Workout-Aware Nutrition, Smart Food Swaps, and Daily Hydration Tracking.',
            style: TextStyle(
              color: c.textSecondary,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onEditGoal,
            icon: const Icon(Icons.tune_rounded, size: 16),
            label: const Text('Adjust Targets & Weight'),
            style: OutlinedButton.styleFrom(
              foregroundColor: c.primary,
              side: BorderSide(color: c.primary.withAlpha(120)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
