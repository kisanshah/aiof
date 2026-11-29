import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/history_models.dart';
import 'history_stat_row.dart';

/// A finished workout as it appears in the history list: identity, the three
/// headline numbers, and the muscles it actually hit.
class HistoryCard extends StatelessWidget {
  const HistoryCard({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onDelete,
  });

  static final DateFormat _timestamp = DateFormat('EEE, d MMM · HH:mm');

  final WorkoutHistoryEntry entry;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final units = context.units;
    final discarded = entry.status == SessionStatus.discarded;

    return Material(
      color: c.surface,
      borderRadius: AppRadii.rLg,
      child: InkWell(
        onTap: onTap,
        onLongPress: onDelete,
        borderRadius: AppRadii.rLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rLg,
            border: Border.all(color: c.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          context.text.bold18.copyWith(color: c.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      _timestamp.format(entry.startedAt),
                      style: context.text.regular13
                          .copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onDelete,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.sm),
                  child: Icon(
                    HugeIcons.strokeRoundedDelete02,
                    size: 20,
                    color: c.textTertiary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          HistoryStatRow(
            stats: [
              HistoryStat(
                value: Formatters.weightWithUnit(
                  units,
                  entry.totalVolumeKg,
                  decimals: 0,
                ),
                label: 'Volume',
              ),
              HistoryStat(value: '${entry.completedSetCount}', label: 'Sets'),
              HistoryStat(
                value: Formatters.compactDuration(entry.duration),
                label: 'Duration',
              ),
            ],
          ),
          if (discarded ||
              entry.hasPersonalRecord ||
              entry.topMuscles.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (discarded)
                  InfoPill(
                    label: 'Discarded',
                    color: c.danger,
                    background: c.danger.withValues(alpha: 0.12),
                  ),
                if (entry.hasPersonalRecord)
                  InfoPill(
                    label: entry.prExerciseNames.length == 1
                        ? '1 PR'
                        : '${entry.prExerciseNames.length} PRs',
                    icon: HugeIcons.strokeRoundedMedal01,
                    color: c.warning,
                    background: c.warning.withValues(alpha: 0.14),
                  ),
                for (final muscle in entry.topMuscles)
                  InfoPill(label: muscle.label),
              ],
            ),
          ],
            ],
          ),
        ),
      ),
    );
  }
}
