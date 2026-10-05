import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../domain/models/weekly_adherence.dart';

/// Card showing 7-day rolling adherence, calorie banking, and streak.
class WeeklyAdherenceCard extends StatelessWidget {
  const WeeklyAdherenceCard({
    super.key,
    required this.adherence,
  });

  final WeeklyAdherence adherence;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final streak = adherence.streakDays;
    final avgCal = adherence.averageCalories;
    final targetCal = adherence.targetCalories;
    final netDiff = adherence.netCalorieDifference;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_today_rounded, size: 16, color: c.primary),
                  const SizedBox(width: 8),
                  Text(
                    '7-Day Adherence & Banking',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              if (streak > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFB8500).withAlpha(40),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '🔥 $streak-Day Streak',
                    style: const TextStyle(
                      color: Color(0xFFFB8500),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // 7-Day Dot/Bar Visual
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: adherence.days.map((day) {
              Color indicatorColor;
              IconData statusIcon;

              if (!day.isLogged) {
                indicatorColor = c.surfaceSunken;
                statusIcon = Icons.remove;
              } else if (day.isTargetMet) {
                indicatorColor = const Color(0xFF2BB57E);
                statusIcon = Icons.check_rounded;
              } else {
                indicatorColor = const Color(0xFFE0A94A);
                statusIcon = Icons.circle;
              }

              return Column(
                children: [
                  Text(
                    day.dayLabel,
                    style: TextStyle(
                      color: c.textTertiary,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: indicatorColor.withAlpha(day.isLogged ? 40 : 255),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: day.isLogged ? indicatorColor : c.border,
                        width: 1.5,
                      ),
                    ),
                    child: Icon(
                      statusIcon,
                      size: 16,
                      color: day.isLogged ? indicatorColor : c.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    day.isLogged ? '${day.calories}' : '-',
                    style: TextStyle(
                      color: day.isLogged ? c.textPrimary : c.textTertiary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Rolling Averages & Net Balance Row
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '7-DAY ROLLING AVERAGE',
                      style: TextStyle(
                        color: c.textTertiary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      avgCal > 0 ? '$avgCal kcal / day' : 'No logs yet',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Daily target: $targetCal kcal',
                      style: TextStyle(color: c.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
              Container(width: 1, height: 36, color: c.border),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'WEEKLY CALORIE BANK',
                      style: TextStyle(
                        color: c.textTertiary,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      netDiff == 0
                          ? 'Balanced (±0 kcal)'
                          : netDiff < 0
                              ? '${netDiff.abs()} kcal Under'
                              : '+$netDiff kcal Surplus',
                      style: TextStyle(
                        color: netDiff.abs() <= 300
                            ? const Color(0xFF2BB57E)
                            : (netDiff > 0 ? c.warning : c.textPrimary),
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'Across logged days',
                      style: TextStyle(color: c.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
