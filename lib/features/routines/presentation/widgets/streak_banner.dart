import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../domain/streak_models.dart';

/// The top streak header card designed to keep motivation high.
class StreakMaintainBanner extends StatelessWidget {
  const StreakMaintainBanner({super.key, required this.streakInfo});

  final StreakInfo streakInfo;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hasActiveStreak =
        streakInfo.isStreakActive && streakInfo.currentStreak > 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rXl,
        border: Border.all(
          color: hasActiveStreak
              ? c.accentPeach.withValues(alpha: 0.5)
              : c.border,
        ),
        boxShadow: hasActiveStreak
            ? [
                BoxShadow(
                  color: c.accentPeach.withValues(alpha: 0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: (hasActiveStreak ? c.accentPeach : c.surfaceSunken)
                      .withValues(alpha: 0.2),
                  borderRadius: AppRadii.rMd,
                ),
                child: Icon(
                  HugeIcons.strokeRoundedFire,
                  size: 26,
                  color: hasActiveStreak ? c.accentPeach : c.textTertiary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '${streakInfo.currentStreak}',
                          style: context.text.bold28.copyWith(
                            color: c.textPrimary,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          streakInfo.currentStreak == 1
                              ? 'Day Streak'
                              : 'Days Streak',
                          style: context.text.bold18.copyWith(
                            color: hasActiveStreak
                                ? c.accentPeach
                                : c.textSecondary,
                            height: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      _streakStatusText(streakInfo),
                      style: context.text.regular13.copyWith(
                        color: hasActiveStreak
                            ? c.textPrimary
                            : c.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _StreakStat(
                label: 'Best Streak',
                value: '${streakInfo.longestStreak}d',
                icon: HugeIcons.strokeRoundedMedal01,
              ),
              Container(
                width: 1,
                height: 28,
                color: c.border,
              ),
              _StreakStat(
                label: 'Active Days',
                value: '${streakInfo.totalActiveDays}d',
                icon: HugeIcons.strokeRoundedCalendar03,
              ),
              Container(
                width: 1,
                height: 28,
                color: c.border,
              ),
              _StreakStat(
                label: 'This Month',
                value: '${streakInfo.thisMonthActiveDays}d',
                icon: HugeIcons.strokeRoundedDumbbell01,
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _streakStatusText(StreakInfo info) {
    if (info.workedOutToday) {
      return 'Streak locked for today! Great job! 🔥';
    } else if (info.isStreakActive && info.currentStreak > 0) {
      return 'Log a workout today to keep your streak going!';
    } else {
      return 'Complete a workout to ignite your streak!';
    }
  }
}

class _StreakStat extends StatelessWidget {
  const _StreakStat({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: c.textTertiary),
              const SizedBox(width: 4),
              Text(
                value,
                style: context.text.bold16.copyWith(color: c.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: context.text.regular11.copyWith(color: c.textSecondary),
          ),
        ],
      ),
    );
  }
}
