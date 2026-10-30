import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../cubit/active_workout_cubit.dart';

/// Countdown rest-timer banner shown while resting. Collapses to nothing when
/// no rest is running. Offers +15s and Skip controls.
class RestTimerBar extends StatelessWidget {
  const RestTimerBar({
    super.key,
    required this.listenable,
    required this.onAdd,
    required this.onSkip,
  });

  final ValueListenable<RestState?> listenable;
  final VoidCallback onAdd;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ValueListenableBuilder<RestState?>(
      valueListenable: listenable,
      builder: (_, rest, __) {
        if (rest == null) return const SizedBox.shrink();
        return Container(
          margin: const EdgeInsets.fromLTRB(
              AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.sm),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: c.primarySoft,
            borderRadius: AppRadii.rLg,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text('REST',
                      style: context.text.overline.copyWith(color: c.onPrimarySoft)),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    Formatters.duration(rest.remaining),
                    style: context.text.numericMd.copyWith(color: c.onPrimarySoft),
                  ),
                  const Spacer(),
                  _PillButton(label: '+15s', onTap: onAdd, color: c.onPrimarySoft),
                  const SizedBox(width: AppSpacing.sm),
                  _PillButton(label: 'Skip', onTap: onSkip, color: c.onPrimarySoft),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ClipRRect(
                borderRadius: AppRadii.rPill,
                child: LinearProgressIndicator(
                  value: rest.progress.clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: c.primary.withValues(alpha: 0.18),
                  valueColor: AlwaysStoppedAnimation(c.primary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({required this.label, required this.onTap, required this.color});
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: 0.4)),
          borderRadius: AppRadii.rPill,
        ),
        child: Text(label,
            style: context.text.semibold13.copyWith(color: color, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
