import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Entry point for starting a workout. The live tracker arrives in Phase 3;
/// for now this presents the planned options and notes their status.
Future<void> showStartWorkoutSheet(BuildContext context) {
  return showAppBottomSheet(
    context,
    isScrollControlled: false,
    builder: (sheetContext) {
      final c = sheetContext.colors;
      void comingSoon() {
        Navigator.of(sheetContext).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The live workout tracker arrives in the next phase.'),
          ),
        );
      }

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            SheetHeader(
              title: 'Start a workout',
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            _StartOption(
              icon: HugeIcons.strokeRoundedFlash,
              title: 'Quick Start',
              subtitle: 'Begin a blank session and add exercises on the fly',
              onTap: comingSoon,
            ),
            _StartOption(
              icon: HugeIcons.strokeRoundedNote01,
              title: 'From a routine',
              subtitle: 'Clone one of your templates into a live session',
              onTap: comingSoon,
            ),
            const SizedBox(height: AppSpacing.lg),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              child: Text(
                'Live logging, timers and the floating mini-player are on the way.',
                textAlign: TextAlign.center,
                style: AppTypography.bodySm.copyWith(color: c.textTertiary),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      );
    },
  );
}

class _StartOption extends StatelessWidget {
  const _StartOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(color: c.primarySoft, borderRadius: AppRadii.rMd),
        child: Icon(icon, color: c.primary, size: 22),
      ),
      title: Text(title, style: AppTypography.titleMd.copyWith(color: c.textPrimary)),
      subtitle: Text(subtitle, style: AppTypography.bodySm.copyWith(color: c.textSecondary)),
      trailing: Icon(HugeIcons.strokeRoundedArrowRight01, size: 18, color: c.textTertiary),
    );
  }
}
