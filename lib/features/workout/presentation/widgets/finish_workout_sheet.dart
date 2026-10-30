import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/active_models.dart';

/// The user's completion choice.
class FinishChoice {
  const FinishChoice({required this.syncToPlan});
  final bool syncToPlan;
}

/// Completion summary: total duration, volume and completed sets, with an
/// optional Sync-to-Plan toggle (only when the session came from a template).
Future<FinishChoice?> showFinishSheet(
  BuildContext context, {
  required ActiveSession session,
  required Duration elapsed,
}) {
  return showAppBottomSheet<FinishChoice>(
    context,
    isScrollControlled: false,
    builder: (sheetContext) {
      final canSync = session.templateId != null;
      var sync = false;
      return StatefulBuilder(
        builder: (context, setState) {
          final c = context.colors;
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SheetHandle(),
                SheetHeader(
                  title: 'Finish workout?',
                  subtitle: session.title,
                  onClose: () => Navigator.of(sheetContext).pop(),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                  child: Row(
                    children: [
                      _Stat(
                        icon: HugeIcons.strokeRoundedClock01,
                        value: Formatters.duration(elapsed),
                        label: 'Duration',
                      ),
                      _Stat(
                        icon: HugeIcons.strokeRoundedDumbbell01,
                        value: '${session.totalVolume.toStringAsFixed(0)} kg',
                        label: 'Volume',
                      ),
                      _Stat(
                        icon: HugeIcons.strokeRoundedTick02,
                        value: '${session.completedSetCount}',
                        label: 'Sets',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (canSync)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md, vertical: 4),
                      decoration: BoxDecoration(
                        color: c.surfaceSunken,
                        borderRadius: AppRadii.rMd,
                      ),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        activeColor: c.primary,
                        value: sync,
                        onChanged: (v) => setState(() => sync = v),
                        title: Text('Sync to Plan',
                            style: context.text.semibold16.copyWith(color: c.textPrimary)),
                        subtitle: Text(
                          "Update this routine's targets with today's numbers",
                          style: context.text.regular13.copyWith(color: c.textSecondary),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () => Navigator.of(sheetContext)
                              .pop(FinishChoice(syncToPlan: sync)),
                          icon: const Icon(HugeIcons.strokeRoundedTick02),
                          label: const Text('Finish workout'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      SizedBox(
                        width: double.infinity,
                        child: TextButton(
                          style: TextButton.styleFrom(
                              foregroundColor: c.textSecondary),
                          onPressed: () => Navigator.of(sheetContext).pop(),
                          child: const Text('Keep going'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: c.surfaceSunken,
          borderRadius: AppRadii.rMd,
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: c.primary),
            const SizedBox(height: 6),
            FittedBox(
              child: Text(value,
                  style: context.text.numericMd.copyWith(color: c.textPrimary)),
            ),
            const SizedBox(height: 2),
            Text(label,
                style: context.text.medium12.copyWith(color: c.textTertiary)),
          ],
        ),
      ),
    );
  }
}
