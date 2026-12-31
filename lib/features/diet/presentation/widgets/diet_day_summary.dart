import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/theme.dart';
import '../../domain/day_totals.dart';
import '../cubit/daily_diet_cubit.dart';

/// Previous / next day switcher for the Diet tab.
class DietDayNavigator extends StatelessWidget {
  const DietDayNavigator({super.key, required this.state});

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

/// Daily calorie and macro progress card.
class DietCalorieSummary extends StatelessWidget {
  const DietCalorieSummary({
    super.key,
    required this.totals,
    required this.goal,
  });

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
