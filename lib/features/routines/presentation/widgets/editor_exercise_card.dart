import 'package:aiof/core/settings/settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/template_models.dart';
import 'editor_set_row.dart';

/// An exercise block in the routine builder: header with drag handle + remove,
/// column labels, the planned set rows, and an "add set" affordance.
class EditorExerciseCard extends StatelessWidget {
  const EditorExerciseCard({
    super.key,
    required this.index,
    required this.exercise,
    required this.onRemove,
    required this.onAddSet,
    required this.onSetType,
    required this.onReps,
    required this.onWeight,
    required this.onDeleteSet,
  });

  final int index;
  final TemplateExerciseDraft exercise;
  final VoidCallback onRemove;
  final VoidCallback onAddSet;
  final void Function(String setId, SetType type) onSetType;
  final void Function(String setId, int? reps) onReps;
  final void Function(String setId, double? weight) onWeight;
  final void Function(String setId) onDeleteSet;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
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
                index: index,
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.exercise.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.semibold16.copyWith(color: c.textPrimary),
                    ),
                    Text(
                      exercise.exercise.primaryMuscle.label,
                      style: context.text.medium12.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onRemove,
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(HugeIcons.strokeRoundedCancel01,
                      size: 18, color: c.textTertiary),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const SizedBox(width: 40, child: _Label('SET')),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Center(
                  child: _Label(context.units.weightUnit.toUpperCase()),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(child: Center(child: _Label('REPS'))),
              const SizedBox(width: 40),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < exercise.sets.length; i++)
            EditorSetRow(
              key: ValueKey(exercise.sets[i].id),
              position: i + 1,
              set: exercise.sets[i],
              onTypeTap: () async {
                final picked =
                    await showSetTypeSheet(context, exercise.sets[i].setType);
                if (picked != null) onSetType(exercise.sets[i].id, picked);
              },
              onReps: (v) => onReps(exercise.sets[i].id, v),
              onWeight: (v) => onWeight(exercise.sets[i].id, v),
              onDelete: () => onDeleteSet(exercise.sets[i].id),
            ),
          const SizedBox(height: AppSpacing.xs),
          _AddSetButton(onTap: onAddSet),
        ],
      ),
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
