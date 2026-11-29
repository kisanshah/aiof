import 'package:material_ui/material_ui.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';

/// Horizontal bars of total volume (Σ weight × reps) by muscle group.
class VolumeBreakdown extends StatelessWidget {
  const VolumeBreakdown({super.key, required this.volumeByCategory});

  final Map<MuscleCategory, double> volumeByCategory;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final entries = volumeByCategory.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (entries.isEmpty) {
      return Text('No volume logged yet.',
          style: context.text.regular14.copyWith(color: c.textTertiary));
    }
    final max = entries.first.value;

    return Column(
      children: [
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Row(
              children: [
                SizedBox(
                  width: 84,
                  child: Row(
                    children: [
                      Icon(entry.key.icon, size: 15, color: c.textTertiary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(entry.key.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.regular13.copyWith(color: c.textSecondary)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        height: 10,
                        decoration: BoxDecoration(
                          color: c.surfaceSunken,
                          borderRadius: AppRadii.rPill,
                        ),
                      ),
                      FractionallySizedBox(
                        widthFactor: (entry.value / max).clamp(0.02, 1.0),
                        child: Container(
                          height: 10,
                          decoration: BoxDecoration(
                            color: c.primary,
                            borderRadius: AppRadii.rPill,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 64,
                  child: Text(
                    '${entry.value.toStringAsFixed(0)} kg',
                    textAlign: TextAlign.right,
                    style: context.text.medium12.copyWith(color: c.textPrimary),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
