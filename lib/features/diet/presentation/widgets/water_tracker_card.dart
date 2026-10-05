import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/theme.dart';
import '../cubit/daily_diet_cubit.dart';

/// Card for tracking daily hydration with 1-tap quick buttons.
class WaterTrackerCard extends StatelessWidget {
  const WaterTrackerCard({
    super.key,
    required this.waterMl,
    this.targetMl = 3000,
  });

  final int waterMl;
  final int targetMl;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<DailyDietCubit>();
    final progress = (waterMl / targetMl).clamp(0.0, 1.0);
    const waterColor = Color(0xFF0096C7);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.water_drop_rounded, size: 20, color: waterColor),
                  const SizedBox(width: 8),
                  Text(
                    'Hydration',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Text(
                '$waterMl / $targetMl ml',
                style: TextStyle(
                  color: c.textSecondary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Liquid Progress Indicator
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: c.surfaceSunken,
              valueColor: const AlwaysStoppedAnimation<Color>(waterColor),
            ),
          ),
          const SizedBox(height: 14),

          // Quick Increment Buttons
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    cubit.addWater(250);
                  },
                  icon: const Icon(Icons.add, size: 14, color: waterColor),
                  label: const Text('+250 ml (Glass)', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.textPrimary,
                    side: BorderSide(color: c.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    cubit.addWater(500);
                  },
                  icon: const Icon(Icons.add, size: 14, color: waterColor),
                  label: const Text('+500 ml (Bottle)', style: TextStyle(fontSize: 12)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: c.textPrimary,
                    side: BorderSide(color: c.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                  ),
                ),
              ),
              if (waterMl > 0) ...[
                const SizedBox(width: 6),
                IconButton(
                  icon: Icon(Icons.remove_circle_outline, color: c.textTertiary, size: 20),
                  tooltip: 'Subtract 250ml',
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    cubit.removeWater(250);
                  },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
