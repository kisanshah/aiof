import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../domain/services/diet_rebalancer.dart';

/// Guilt-free dynamic auto-rebalancing banner that adjusts remaining meals.
class SmartRebalanceBanner extends StatelessWidget {
  const SmartRebalanceBanner({
    super.key,
    required this.rebalance,
  });

  final RebalanceResult rebalance;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final isOver = rebalance.isOverTarget;
    final nextMeal = rebalance.nextMealType;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isOver ? c.primarySoft : c.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isOver ? c.primary.withAlpha(120) : c.border,
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isOver ? c.primary : c.surfaceSunken,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.auto_awesome,
              size: 18,
              color: isOver ? c.onPrimary : c.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Smart Auto-Rebalance',
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (nextMeal != null && !isOver)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: c.primarySoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${nextMeal.emoji} ${nextMeal.label}: ${rebalance.recommendedNextMealCalories} kcal',
                          style: TextStyle(
                            color: c.primary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  rebalance.coachingTip,
                  style: TextStyle(
                    color: c.textSecondary,
                    fontSize: 12,
                    height: 1.35,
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
