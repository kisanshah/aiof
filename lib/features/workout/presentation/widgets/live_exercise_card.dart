import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/active_models.dart';
import '../cubit/active_workout_cubit.dart';
import 'live_set_row.dart';

/// A live exercise block: collapsible header (drag handle, identity, overflow
/// menu), adaptive column labels, the logger set rows, and an "add set"
/// affordance. The set matching [currentSetId] is highlighted as next-up.
class LiveExerciseCard extends StatefulWidget {
  const LiveExerciseCard({
    super.key,
    required this.index,
    required this.exercise,
    required this.currentSetId,
    required this.onRemove,
    required this.onReplace,
    required this.onAddSet,
    required this.onSetType,
    required this.onToggleComplete,
    required this.onWeight,
    required this.onReps,
    required this.onSeconds,
    required this.onDeleteSet,
    required this.setTimer,
    required this.onStartTimer,
    required this.onStopTimer,
  });

  final int index;
  final ActiveExercise exercise;
  final String? currentSetId;
  final VoidCallback onRemove;
  final VoidCallback onReplace;
  final VoidCallback onAddSet;
  final void Function(String setId, SetType type) onSetType;
  final void Function(String setId) onToggleComplete;
  final void Function(String setId, double? weight) onWeight;
  final void Function(String setId, int? reps) onReps;
  final void Function(String setId, int? seconds) onSeconds;
  final void Function(String setId) onDeleteSet;

  /// The hold in progress anywhere in the session, so a timed row can tell
  /// whether it is the one running.
  final ValueListenable<SetTimerState?> setTimer;
  final void Function(String setId) onStartTimer;
  final VoidCallback onStopTimer;

  @override
  State<LiveExerciseCard> createState() => _LiveExerciseCardState();
}

class _LiveExerciseCardState extends State<LiveExerciseCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final exercise = widget.exercise;
    final tracking = exercise.tracking;
    // Draw attention to the card holding the next-up set.
    final holdsCurrent =
        widget.currentSetId != null &&
        exercise.sets.any((s) => s.id == widget.currentSetId);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(
          color: holdsCurrent ? c.primary.withValues(alpha: 0.4) : c.border,
        ),
        borderRadius: AppRadii.rLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ReorderableDragStartListener(
                index: widget.index,
                child: Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: Icon(HugeIcons.strokeRoundedDragDropVertical,
                      size: 20, color: c.textTertiary),
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: c.surfaceSunken, borderRadius: AppRadii.rSm),
                child:
                    Icon(exercise.category.icon, size: 20, color: c.textSecondary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(exercise.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.semibold16
                              .copyWith(color: c.textPrimary)),
                      Text(
                        '${exercise.primaryMuscle.label}  ·  '
                        '${exercise.completedSets}/${exercise.sets.length} sets',
                        style: context.text.medium12
                            .copyWith(color: c.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _expanded = !_expanded),
                icon: AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: AppMotion.fast,
                  child: Icon(HugeIcons.strokeRoundedArrowDown01,
                      size: 20, color: c.textTertiary),
                ),
                splashRadius: 20,
              ),
              GestureDetector(
                onTap: () => _showMenu(context),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(HugeIcons.strokeRoundedMoreVertical,
                      size: 20, color: c.textTertiary),
                ),
              ),
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: AppSpacing.md),
            _ColumnLabels(tracking: tracking),
            const SizedBox(height: AppSpacing.sm),
            for (var i = 0; i < exercise.sets.length; i++)
              LiveSetRow(
                key: ValueKey(exercise.sets[i].id),
                position: i + 1,
                set: exercise.sets[i],
                tracking: tracking,
                isCurrent: exercise.sets[i].id == widget.currentSetId,
                onTypeTap: () async {
                  final picked =
                      await showSetTypeSheet(context, exercise.sets[i].setType);
                  if (picked != null) widget.onSetType(exercise.sets[i].id, picked);
                },
                onToggleComplete: () =>
                    widget.onToggleComplete(exercise.sets[i].id),
                onWeight: (v) => widget.onWeight(exercise.sets[i].id, v),
                onReps: (v) => widget.onReps(exercise.sets[i].id, v),
                onSeconds: (v) => widget.onSeconds(exercise.sets[i].id, v),
                onDelete: () => widget.onDeleteSet(exercise.sets[i].id),
                setTimer: widget.setTimer,
                onStartTimer: () => widget.onStartTimer(exercise.sets[i].id),
                onStopTimer: widget.onStopTimer,
              ),
            const SizedBox(height: AppSpacing.xs),
            _AddSetButton(onTap: widget.onAddSet),
          ],
        ],
      ),
    );
  }

  void _showMenu(BuildContext context) {
    showAppBottomSheet(
      context,
      isScrollControlled: false,
      builder: (sheetContext) {
        final c = sheetContext.colors;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SizedBox(height: AppSpacing.sm),
              ListTile(
                leading: Icon(HugeIcons.strokeRoundedRepeat, color: c.textPrimary),
                title: Text('Replace exercise',
                    style: context.text.semibold16.copyWith(color: c.textPrimary)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.onReplace();
                },
              ),
              ListTile(
                leading: Icon(HugeIcons.strokeRoundedDelete02, color: c.danger),
                title: Text('Remove exercise',
                    style: context.text.semibold16.copyWith(color: c.danger)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  widget.onRemove();
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        );
      },
    );
  }
}

/// Column headers matching the set row's fields for the active tracking mode.
class _ColumnLabels extends StatelessWidget {
  const _ColumnLabels({required this.tracking});
  final TrackingType tracking;

  @override
  Widget build(BuildContext context) {
    final valueLabels = <String>[
      if (tracking.hasWeight) context.units.weightUnit.toUpperCase(),
      if (tracking.hasReps) 'REPS',
      if (tracking.isTimed) 'TIME',
    ];
    return Row(
      children: [
        const SizedBox(width: 38, child: _Label('SET')),
        const SizedBox(width: AppSpacing.sm),
        for (var i = 0; i < valueLabels.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: Center(child: _Label(valueLabels[i]))),
        ],
        const SizedBox(width: AppSpacing.sm),
        const SizedBox(width: 40, child: Center(child: _Label('✓'))),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        textAlign: TextAlign.center,
        style: context.text.overline.copyWith(color: context.colors.textTertiary));
  }
}

class _AddSetButton extends StatelessWidget {
  const _AddSetButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.primarySoft,
      borderRadius: AppRadii.rSm,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rSm,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(HugeIcons.strokeRoundedAdd01, size: 16, color: c.onPrimarySoft),
              const SizedBox(width: 6),
              Text('Add set',
                  style: context.text.semibold13.copyWith(color: c.onPrimarySoft)),
            ],
          ),
        ),
      ),
    );
  }
}
