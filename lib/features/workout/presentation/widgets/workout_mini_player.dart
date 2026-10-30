import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/theme.dart';
import '../cubit/active_workout_cubit.dart';
import 'workout_clock.dart';

/// The persistent floating workout bar rendered above the bottom nav while a
/// session is active. Shows the workout name + live duration and resumes the
/// live screen on tap. PRD 2.3.C.
class WorkoutMiniPlayer extends StatelessWidget {
  const WorkoutMiniPlayer({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<ActiveWorkoutCubit>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.sm, 0, AppSpacing.sm, AppSpacing.xs),
      child: Material(
        color: c.primary,
        borderRadius: AppRadii.rLg,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.rLg,
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(HugeIcons.strokeRoundedWorkoutRun,
                      color: Colors.white, size: 18),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      BlocBuilder<ActiveWorkoutCubit, ActiveWorkoutState>(
                        builder: (context, state) => Text(
                          state.session?.title ?? 'Workout',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.semibold13.copyWith(
                            color: c.onPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      WorkoutClock(
                        listenable: cubit.elapsed,
                        style: context.text.medium12.copyWith(
                          color: c.onPrimary.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
                Text('Resume',
                    style: context.text.semibold13.copyWith(color: c.onPrimary)),
                const SizedBox(width: 4),
                Icon(HugeIcons.strokeRoundedArrowUp01, color: c.onPrimary, size: 18),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
