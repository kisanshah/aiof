import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../domain/analytics_models.dart';

/// Estimated 1-rep max per exercise (Brzycki), best-first.
class OneRmList extends StatelessWidget {
  const OneRmList({super.key, required this.oneRms, this.limit = 8});

  final List<ExerciseOneRm> oneRms;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (oneRms.isEmpty) {
      return Text('Log a few weighted sets to estimate your 1RM.',
          style: context.text.regular14.copyWith(color: c.textTertiary));
    }
    final shown = oneRms.take(limit).toList();
    return Column(
      children: [
        for (final e in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.exerciseName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.semibold16.copyWith(color: c.textPrimary)),
                      Text('best: ${e.weight.toStringAsFixed(0)} kg × ${e.reps}',
                          style: context.text.medium12.copyWith(color: c.textTertiary)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${e.oneRm.toStringAsFixed(0)} kg',
                        style: context.text.numericMd.copyWith(color: c.primary)),
                    Text('est. 1RM',
                        style: context.text.medium12.copyWith(color: c.textTertiary)),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
