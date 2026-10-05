import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/theme.dart';

/// Banner connecting workout logging with active nutritional timing windows.
class WorkoutNutritionBanner extends StatelessWidget {
  const WorkoutNutritionBanner({
    super.key,
    required this.workout,
    required this.isPostWorkoutWindow,
  });

  final WorkoutSession workout;
  final bool isPostWorkoutWindow;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isPostWorkoutWindow ? const Color(0xFF1E2638) : c.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isPostWorkoutWindow ? const Color(0xFF4A90E2) : c.border,
          width: isPostWorkoutWindow ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isPostWorkoutWindow
                  ? const Color(0xFF4A90E2).withAlpha(50)
                  : c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPostWorkoutWindow
                  ? HugeIcons.strokeRoundedFlash
                  : HugeIcons.strokeRoundedDumbbell01,
              size: 20,
              color: isPostWorkoutWindow ? const Color(0xFF4A90E2) : c.primary,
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
                      workout.title,
                      style: TextStyle(
                        color: c.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isPostWorkoutWindow)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFF4A90E2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'POST-WORKOUT WINDOW',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  isPostWorkoutWindow
                      ? 'Protein synthesis is peaked. Aim for 30–40g fast-digesting protein (Whey, Eggs, Greek Yogurt) & carbs to accelerate muscle recovery.'
                      : 'Workout logged for today. Ensure you hit your protein target to support tissue repair.',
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
