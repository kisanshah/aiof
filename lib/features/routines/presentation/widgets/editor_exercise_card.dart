import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/template_models.dart';
import 'editor_set_row.dart';

/// An exercise block in the routine builder: header with drag handle, collapse
/// toggle and remove; a tracking-mode selector; adaptive column labels; the
/// planned set rows; and an "add set" affordance.
class EditorExerciseCard extends StatefulWidget {
  const EditorExerciseCard({
    super.key,
    required this.index,
    required this.exercise,
    required this.onRemove,
    required this.onAddSet,
    required this.onTracking,
    required this.onSetType,
    required this.onReps,
    required this.onWeight,
    required this.onSeconds,
    required this.onDeleteSet,
  });

  final int index;
  final TemplateExerciseDraft exercise;
  final VoidCallback onRemove;
  final VoidCallback onAddSet;
  final ValueChanged<TrackingType> onTracking;
  final void Function(String setId, SetType type) onSetType;
  final void Function(String setId, int? reps) onReps;
  final void Function(String setId, double? weight) onWeight;
  final void Function(String setId, int? seconds) onSeconds;
  final void Function(String setId) onDeleteSet;

  @override
  State<EditorExerciseCard> createState() => _EditorExerciseCardState();
}

class _EditorExerciseCardState extends State<EditorExerciseCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final exercise = widget.exercise;
    final tracking = exercise.tracking;
    final setCount = exercise.sets.length;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: c.border),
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
                  color: c.surfaceSunken,
                  borderRadius: AppRadii.rSm,
                ),
                child: Icon(exercise.exercise.category.icon,
                    size: 20, color: c.textSecondary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.semibold16
                            .copyWith(color: c.textPrimary),
                      ),
                      Text(
                        _expanded
                            ? exercise.exercise.primaryMuscle.label
                            : '$setCount set${setCount == 1 ? '' : 's'} · '
                                '${tracking.label}',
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
                onTap: widget.onRemove,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(HugeIcons.strokeRoundedCancel01,
                      size: 18, color: c.textTertiary),
                ),
              ),
            ],
          ),
          if (_expanded) ...[
            const SizedBox(height: AppSpacing.md),
            AppSegmentedControl<TrackingType>(
              value: tracking,
              onChanged: widget.onTracking,
              segments: const [
                AppSegment(
                    value: TrackingType.weightReps, label: 'Weight & reps'),
                AppSegment(value: TrackingType.repsOnly, label: 'Reps'),
                AppSegment(value: TrackingType.timed, label: 'Time'),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _ColumnLabels(tracking: tracking),
            const SizedBox(height: AppSpacing.sm),
            for (var i = 0; i < exercise.sets.length; i++)
              EditorSetRow(
                key: ValueKey('${exercise.sets[i].id}_${tracking.name}'),
                position: i + 1,
                set: exercise.sets[i],
                tracking: tracking,
                onTypeTap: () async {
                  final picked =
                      await showSetTypeSheet(context, exercise.sets[i].setType);
                  if (picked != null) widget.onSetType(exercise.sets[i].id, picked);
                },
                onReps: (v) => widget.onReps(exercise.sets[i].id, v),
                onWeight: (v) => widget.onWeight(exercise.sets[i].id, v),
                onSeconds: (v) => widget.onSeconds(exercise.sets[i].id, v),
                onDelete: () => widget.onDeleteSet(exercise.sets[i].id),
              ),
            const SizedBox(height: AppSpacing.xs),
            _AddSetButton(onTap: widget.onAddSet),
          ],
        ],
      ),
    );
  }
}

/// Column headers that match the set row's fields for the active tracking mode.
class _ColumnLabels extends StatelessWidget {
  const _ColumnLabels({required this.tracking});
  final TrackingType tracking;

  @override
  Widget build(BuildContext context) {
    final valueLabels = <String>[
      if (tracking.hasWeight) context.units.weightUnit.toUpperCase(),
      if (tracking.hasReps) 'REPS',
      if (tracking.isTimed) 'TIME (S)',
    ];
    return Row(
      children: [
        const SizedBox(width: 40, child: _Label('SET')),
        const SizedBox(width: AppSpacing.sm),
        for (var i = 0; i < valueLabels.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: Center(child: _Label(valueLabels[i]))),
        ],
        const SizedBox(width: 40),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: context.text.overline.copyWith(color: context.colors.textTertiary),
    );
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
