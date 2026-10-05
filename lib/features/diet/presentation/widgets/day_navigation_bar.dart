import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/theme.dart';
import '../cubit/daily_diet_cubit.dart';
import '../cubit/daily_diet_state.dart';

/// Navigation bar to browse between dates and copy yesterday's meals.
class DayNavigationBar extends StatelessWidget {
  const DayNavigationBar({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<DailyDietCubit>();

    return BlocBuilder<DailyDietCubit, DailyDietState>(
      builder: (context, state) {
        final date = state.selectedDate;
        final isToday = state.isToday;
        final dateLabel = isToday ? 'Today · ${DateFormat('EEE, MMM d').format(date)}' : DateFormat('EEEE, MMM d').format(date);

        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: c.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left_rounded, color: c.textPrimary, size: 24),
                tooltip: 'Previous Day',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  cubit.previousDay();
                },
              ),
              InkWell(
                onTap: isToday
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        cubit.goToToday();
                      },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    children: [
                      Text(
                        dateLabel,
                        style: TextStyle(
                          color: isToday ? c.textPrimary : c.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      if (!isToday) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.replay_rounded, size: 14, color: c.primary),
                      ],
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right_rounded, color: c.textPrimary, size: 24),
                tooltip: 'Next Day',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  cubit.nextDay();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
