import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/database/daos/session_dao.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// Shows the exercise detail bottom sheet: focus areas, preparation, execution
/// steps, form tips and a (Phase 3) performance-history section.
Future<void> showExerciseDetailSheet(BuildContext context, Exercise exercise) {
  return showAppBottomSheet(
    context,
    builder: (_) => _ExerciseDetailSheet(exercise: exercise),
  );
}

class _ExerciseDetailSheet extends StatelessWidget {
  const _ExerciseDetailSheet({required this.exercise});

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SheetHandle(),
            SheetHeader(
              title: exercise.name,
              subtitle: exercise.primaryMuscle.category.label,
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  AppSpacing.xxxl + MediaQuery.viewPaddingOf(context).bottom,
                ),
                children: [
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      InfoPill(
                        label: exercise.equipment.label,
                        icon: exercise.equipment.icon,
                        color: c.onPrimarySoft,
                        background: c.primarySoft,
                      ),
                      if (exercise.isCustom)
                        InfoPill(label: 'Custom', color: c.textSecondary),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  _Section(
                    icon: HugeIcons.strokeRoundedTarget02,
                    title: 'Focus areas',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MuscleRow(label: exercise.primaryMuscle.label, primary: true),
                        for (final m in exercise.secondaryMuscles)
                          _MuscleRow(label: m.label, primary: false),
                      ],
                    ),
                  ),
                  if (exercise.prepInstructions.trim().isNotEmpty)
                    _Section(
                      icon: HugeIcons.strokeRoundedInformationCircle,
                      title: 'Preparation',
                      child: Text(
                        exercise.prepInstructions,
                        style: context.text.regular14.copyWith(
                          color: c.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ),
                  if (exercise.executionSteps.isNotEmpty)
                    _Section(
                      icon: HugeIcons.strokeRoundedCheckList,
                      title: 'Execution',
                      child: Column(
                        children: [
                          for (var i = 0; i < exercise.executionSteps.length; i++)
                            _StepRow(index: i + 1, text: exercise.executionSteps[i]),
                        ],
                      ),
                    ),
                  if (exercise.formTips.isNotEmpty)
                    _Section(
                      icon: HugeIcons.strokeRoundedIdea,
                      title: 'Form tips',
                      child: Column(
                        children: [
                          for (final tip in exercise.formTips)
                            _TipRow(text: tip),
                        ],
                      ),
                    ),
                  _Section(
                    icon: HugeIcons.strokeRoundedClock01,
                    title: 'History',
                    child: _HistoryView(
                      exerciseId: exercise.id,
                      tracking: exercise.tracking,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.child});
  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: c.primary),
              const SizedBox(width: AppSpacing.sm),
              Text(title, style: context.text.bold18.copyWith(color: c.textPrimary)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _MuscleRow extends StatelessWidget {
  const _MuscleRow({required this.label, required this.primary});
  final String label;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: primary ? c.primary : c.textTertiary,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(label, style: context.text.regular14.copyWith(color: c.textPrimary)),
          const SizedBox(width: AppSpacing.sm),
          Text(
            primary ? 'Primary' : 'Secondary',
            style: context.text.medium12.copyWith(
              color: primary ? c.primary : c.textTertiary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.text});
  final int index;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              '$index',
              style: context.text.medium12.copyWith(
                color: c.onPrimarySoft,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: context.text.regular14.copyWith(color: c.textSecondary, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  const _TipRow({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(HugeIcons.strokeRoundedCheckmarkCircle02, size: 16, color: c.success),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: context.text.regular14.copyWith(color: c.textSecondary, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// Past performance for this exercise, loaded from completed session sets.
class _HistoryView extends StatefulWidget {
  const _HistoryView({required this.exerciseId, required this.tracking});

  final String exerciseId;
  final TrackingType tracking;

  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView> {
  // Fetched once so the sheet's drag/animation rebuilds don't restart the
  // query (which would flash "Loading…" or reset the result).
  late final Future<List<SessionSet>> _future =
      getIt<SessionDao>().completedSetsForExercise(widget.exerciseId);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FutureBuilder<List<SessionSet>>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _box(context, c, 'Loading…');
        }
        if (snapshot.hasError) {
          return _box(context, c, 'Could not load history.');
        }
        final sets = [...?snapshot.data]
          ..sort((a, b) => (b.completedAt ?? 0).compareTo(a.completedAt ?? 0));
        if (sets.isEmpty) {
          return _box(context, c,
              'No history yet. Complete a workout with this exercise to track your progress here.');
        }
        return Column(
          children: [
            for (final s in sets.take(12))
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: s.setType.color(c), shape: BoxShape.circle),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    SizedBox(
                      width: 62,
                      child: Text(
                        s.completedAt != null
                            ? DateFormat.MMMd().format(
                                DateTime.fromMillisecondsSinceEpoch(s.completedAt!))
                            : '—',
                        style: context.text.medium12.copyWith(color: c.textTertiary),
                      ),
                    ),
                    Expanded(
                      child: Text(_fmtSet(context, s),
                          style: context.text.regular14.copyWith(color: c.textPrimary)),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  String _fmtSet(BuildContext context, SessionSet s) {
    return Formatters.setValue(
      context.units,
      widget.tracking,
      weightKg: s.actualWeight ?? s.targetWeight,
      reps: s.actualReps ?? s.targetReps,
      seconds: s.actualSeconds ?? s.targetSeconds,
    );
  }

  Widget _box(BuildContext context, AppColors c, String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration:
            BoxDecoration(color: c.surfaceSunken, borderRadius: AppRadii.rMd),
        child: Text(text, style: context.text.regular13.copyWith(color: c.textTertiary)),
      );
}
