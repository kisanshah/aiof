import 'package:aiof/core/settings/settings_cubit.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/active_models.dart';
import 'live_set_row.dart';

/// A live exercise block: header (drag handle, identity, overflow menu),
/// column labels, the logger set rows, and an "add set" affordance.
class LiveExerciseCard extends StatelessWidget {
  const LiveExerciseCard({
    super.key,
    required this.index,
    required this.exercise,
    required this.onRemove,
    required this.onReplace,
    required this.onAddSet,
    required this.onSetType,
    required this.onToggleComplete,
    required this.onWeight,
    required this.onReps,
    required this.onDeleteSet,
  });

  final int index;
  final ActiveExercise exercise;
  final VoidCallback onRemove;
  final VoidCallback onReplace;
  final VoidCallback onAddSet;
  final void Function(String setId, SetType type) onSetType;
  final void Function(String setId) onToggleComplete;
  final void Function(String setId, double? weight) onWeight;
  final void Function(String setId, int? reps) onReps;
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
                    color: c.surfaceSunken, borderRadius: AppRadii.rSm),
                child: Icon(exercise.category.icon, size: 20, color: c.textSecondary),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.semibold16.copyWith(color: c.textPrimary)),
                    Text(
                      '${exercise.primaryMuscle.label}  ·  ${exercise.completedSets}/${exercise.sets.length} sets',
                      style: context.text.medium12.copyWith(color: c.textSecondary),
                    ),
                  ],
                ),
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
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              const SizedBox(width: 38, child: _Label('SET')),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Center(
                  child: _Label(context.units.weightUnit.toUpperCase()),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              const Expanded(child: Center(child: _Label('REPS'))),
              const SizedBox(width: AppSpacing.sm),
              const SizedBox(width: 40, child: Center(child: _Label('✓'))),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          for (var i = 0; i < exercise.sets.length; i++)
            LiveSetRow(
              key: ValueKey(exercise.sets[i].id),
              position: i + 1,
              set: exercise.sets[i],
              onTypeTap: () async {
                final picked =
                    await showSetTypeSheet(context, exercise.sets[i].setType);
                if (picked != null) onSetType(exercise.sets[i].id, picked);
              },
              onToggleComplete: () => onToggleComplete(exercise.sets[i].id),
              onWeight: (v) => onWeight(exercise.sets[i].id, v),
              onReps: (v) => onReps(exercise.sets[i].id, v),
              onDelete: () => onDeleteSet(exercise.sets[i].id),
            ),
          const SizedBox(height: AppSpacing.xs),
          _AddSetButton(onTap: onAddSet),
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
                  onReplace();
                },
              ),
              ListTile(
                leading: Icon(HugeIcons.strokeRoundedDelete02, color: c.danger),
                title: Text('Remove exercise',
                    style: context.text.semibold16.copyWith(color: c.danger)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onRemove();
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
