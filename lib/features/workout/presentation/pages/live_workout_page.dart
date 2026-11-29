import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../exercises/data/exercise_repository.dart';
import '../../domain/active_models.dart';
import '../cubit/active_workout_cubit.dart';
import '../widgets/finish_workout_sheet.dart';
import '../widgets/live_exercise_card.dart';
import '../widgets/workout_clock.dart';

/// The live workout tracker — ghost-text logger, timers and set manipulation
/// against the active session snapshot. Minimising (down chevron) keeps the
/// session running behind the mini-player.
@RoutePage()
class LiveWorkoutPage extends StatefulWidget {
  const LiveWorkoutPage({super.key});

  @override
  State<LiveWorkoutPage> createState() => _LiveWorkoutPageState();
}

class _LiveWorkoutPageState extends State<LiveWorkoutPage> {
  final ScrollController _scroll = ScrollController();

  /// One key per exercise card so the list can be scrolled to the card holding
  /// the current set.
  final Map<String, GlobalKey> _cardKeys = {};

  /// Seeded from the session already in flight, so opening the screen mid-
  /// workout doesn't animate a scroll the user didn't ask for.
  String? _lastExerciseId;

  @override
  void initState() {
    super.initState();
    _lastExerciseId =
        getIt<ActiveWorkoutCubit>().session?.currentExercise?.id;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Brings the exercise owning the current set into view once the pointer
  /// moves on to a different exercise. Advancing between sets of the same
  /// exercise doesn't scroll — that card is already on screen.
  void _followCurrentSet(ActiveWorkoutState state) {
    final id = state.session?.currentExercise?.id;
    if (id == null || id == _lastExerciseId) {
      _lastExerciseId = id;
      return;
    }
    _lastExerciseId = id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _cardKeys[id]?.currentContext;
      if (target == null || !mounted) return;
      Scrollable.ensureVisible(
        target,
        alignment: 0.1,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _addExercises(BuildContext context) async {
    final cubit = context.read<ActiveWorkoutCubit>();
    final ids =
        await context.router.push<List<String>>(const ExercisePickerRoute());
    if (ids == null || ids.isEmpty) return;
    final rows = await getIt<ExerciseRepository>().getByIds(ids);
    if (rows.isNotEmpty) cubit.addExercises(rows);
  }

  Future<void> _replace(BuildContext context, String exerciseId) async {
    final cubit = context.read<ActiveWorkoutCubit>();
    final ids =
        await context.router.push<List<String>>(const ExercisePickerRoute());
    if (ids == null || ids.isEmpty) return;
    final rows = await getIt<ExerciseRepository>().getByIds([ids.first]);
    if (rows.isNotEmpty) cubit.substituteExercise(exerciseId, rows.first);
  }

  Future<void> _finish(BuildContext context) async {
    final cubit = context.read<ActiveWorkoutCubit>();
    final session = cubit.session;
    if (session == null) return;
    final choice = await showFinishSheet(
      context,
      session: session,
      elapsed: cubit.elapsed.value,
    );
    if (choice == null) return;
    await cubit.finish(syncToPlan: choice.syncToPlan);
    if (!context.mounted) return;
    AppSnack.success(context, 'Workout saved');
    context.router.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final cubit = context.read<ActiveWorkoutCubit>();

    return BlocListener<ActiveWorkoutCubit, ActiveWorkoutState>(
      listener: (context, state) => _followCurrentSet(state),
      child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(HugeIcons.strokeRoundedArrowDown01),
          tooltip: 'Minimise',
          onPressed: () => context.router.maybePop(),
        ),
        title: BlocBuilder<ActiveWorkoutCubit, ActiveWorkoutState>(
          builder: (context, state) => Text(
            state.session?.title ?? 'Workout',
            style: context.text.bold18.copyWith(color: c.textPrimary),
          ),
        ),
        actions: [
          // Early-finish lives here only while sets remain; once everything is
          // done the bottom bar shows the primary "Finish workout" button, so
          // there's never two finish controls at once.
          BlocBuilder<ActiveWorkoutCubit, ActiveWorkoutState>(
            builder: (context, state) {
              final session = state.session;
              if (session == null || session.currentSet == null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.md),
                child: TextButton(
                  onPressed: () => _finish(context),
                  child: Text('Finish',
                      style: context.text.semibold13.copyWith(color: c.primary)),
                ),
              );
            },
          ),
        ],
      ),
      body: BlocBuilder<ActiveWorkoutCubit, ActiveWorkoutState>(
        builder: (context, state) {
          final session = state.session;
          if (session == null) {
            return Center(child: CircularProgressIndicator(color: c.primary));
          }
          if (session.exercises.isEmpty) {
            return EmptyState(
              icon: HugeIcons.strokeRoundedDumbbell01,
              title: 'Empty workout',
              message: 'Add your first exercise to start logging.',
              action: FilledButton.icon(
                onPressed: () => _addExercises(context),
                icon: const Icon(HugeIcons.strokeRoundedAdd01),
                label: const Text('Add exercise'),
              ),
            );
          }
          return ReorderableListView(
            scrollController: _scroll,
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen, AppSpacing.xs, AppSpacing.screen, AppSpacing.xxl),
            buildDefaultDragHandles: false,
            onReorderItem: (oldIndex, newIndex) => cubit.reorderExercises(
              oldIndex,
              newIndex > oldIndex ? newIndex + 1 : newIndex,
            ),
            // The stat card scrolls away with the content so a long exercise
            // list gets the full screen height.
            header: _WorkoutHeader(session: session, elapsed: cubit.elapsed),
            footer: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _addExercises(context),
                  icon: const Icon(HugeIcons.strokeRoundedAdd01),
                  label: const Text('Add exercise'),
                ),
              ),
            ),
            children: [
              for (var i = 0; i < session.exercises.length; i++)
                Padding(
                  key: ValueKey(session.exercises[i].id),
                  padding: const EdgeInsets.only(bottom: AppSpacing.md),
                  child: LiveExerciseCard(
                                key: _cardKeys.putIfAbsent(
                                    session.exercises[i].id, () => GlobalKey()),
                                index: i,
                                exercise: session.exercises[i],
                                currentSetId: session.currentSet?.id,
                                onRemove: () =>
                                    cubit.removeExercise(session.exercises[i].id),
                                onReplace: () =>
                                    _replace(context, session.exercises[i].id),
                                onAddSet: () =>
                                    cubit.addSet(session.exercises[i].id),
                                onSetType: (setId, type) => cubit.setSetType(
                                    session.exercises[i].id, setId, type),
                                onToggleComplete: (setId) => cubit
                                    .toggleSetComplete(session.exercises[i].id, setId),
                                onWeight: (setId, w) => cubit.setActualWeight(
                                    session.exercises[i].id, setId, w),
                                onReps: (setId, r) => cubit.setActualReps(
                                    session.exercises[i].id, setId, r),
                                onSeconds: (setId, s) => cubit.setActualSeconds(
                                    session.exercises[i].id, setId, s),
                                onDeleteSet: (setId) =>
                                    cubit.removeSet(session.exercises[i].id, setId),
                                setTimer: cubit.setTimer,
                                onStartTimer: (setId) => cubit.startSetTimer(
                                    session.exercises[i].id, setId),
                                onStopTimer: cubit.stopSetTimer,
                              ),
                            ),
                        ],
                      );
        },
      ),
      bottomNavigationBar: BlocBuilder<ActiveWorkoutCubit, ActiveWorkoutState>(
        builder: (context, state) {
          final session = state.session;
          if (session == null || session.exercises.isEmpty) {
            return const SizedBox.shrink();
          }
          return _ActionBar(
            session: session,
            inputRevision: cubit.inputRevision,
            onComplete: cubit.completeCurrentSet,
            onFinish: () => _finish(context),
          );
        },
      ),
      ),
    );
  }
}

/// The bottom action bar: while sets remain it shows the next-up set and a
/// "Complete set" button that marks it done and advances the pointer; once
/// everything is done it becomes "Finish workout".
class _ActionBar extends StatelessWidget {
  const _ActionBar({
    required this.session,
    required this.inputRevision,
    required this.onComplete,
    required this.onFinish,
  });

  final ActiveSession session;
  final ValueListenable<int> inputRevision;
  final VoidCallback onComplete;
  final VoidCallback onFinish;

  @override
  Widget build(BuildContext context) {
    // Typing doesn't emit cubit state, so listen for input changes directly —
    // otherwise a freshly added exercise keeps showing "— × —" with the button
    // disabled even after its numbers are filled in.
    return ValueListenableBuilder<int>(
      valueListenable: inputRevision,
      builder: (context, _, __) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final c = context.colors;
    final current = session.currentSet;
    final exercise = session.currentExercise;

    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.md,
        AppSpacing.screen,
        AppSpacing.md + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: current == null || exercise == null
          ? SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onFinish,
                icon: const Icon(HugeIcons.strokeRoundedTick02),
                label: const Text('Finish workout'),
              ),
            )
          : Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'NEXT SET',
                        style: context.text.overline
                            .copyWith(color: c.textTertiary),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _summary(context, exercise, current),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.text.semibold16
                            .copyWith(color: c.textPrimary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                FilledButton.icon(
                  onPressed:
                      current.isLoggable(exercise.tracking) ? onComplete : null,
                  icon: const Icon(HugeIcons.strokeRoundedTick02, size: 20),
                  label: const Text('Complete'),
                ),
              ],
            ),
    );
  }

  /// "{Exercise} · Set n/m · {values}" for the current set. Reads the effective
  /// values — what was typed, falling back to the plan — so an exercise added
  /// mid-session (which has no targets) shows the numbers as they're entered.
  String _summary(
    BuildContext context,
    ActiveExercise exercise,
    ActiveSet set,
  ) {
    final units = context.units;
    final position = exercise.sets.indexWhere((s) => s.id == set.id) + 1;
    final total = exercise.sets.length;

    final String target;
    switch (exercise.tracking) {
      case TrackingType.weightReps:
        final w = set.effectiveWeight;
        final r = set.effectiveReps;
        final weight =
            w == null ? '—' : Formatters.weightWithUnit(units, w);
        target = '$weight × ${r ?? '—'}';
      case TrackingType.repsOnly:
        target = '${set.effectiveReps ?? '—'} reps';
      case TrackingType.timed:
        final s = set.effectiveSeconds;
        target = s == null ? '—' : Formatters.duration(Duration(seconds: s));
    }
    return '${exercise.name} · Set $position/$total · $target';
  }
}

class _WorkoutHeader extends StatelessWidget {
  const _WorkoutHeader({required this.session, required this.elapsed});

  final ActiveSession session;
  final ValueListenable<Duration> elapsed;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rLg,
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          WorkoutClock(
            listenable: elapsed,
            style: context.text.numericXl.copyWith(color: c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _HeaderStat(
                label: 'Volume',
                value: '${session.totalVolume.toStringAsFixed(0)} kg',
              ),
              _HeaderDivider(color: c.border),
              _HeaderStat(
                label: 'Sets',
                value: '${session.completedSetCount}/${session.totalSetCount}',
              ),
              _HeaderDivider(color: c.border),
              _HeaderStat(
                label: 'Exercises',
                value: '${session.exercises.length}',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: context.text.numericMd.copyWith(color: c.textPrimary)),
          const SizedBox(height: 2),
          Text(label, style: context.text.medium12.copyWith(color: c.textTertiary)),
        ],
      ),
    );
  }
}

class _HeaderDivider extends StatelessWidget {
  const _HeaderDivider({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 28, color: color);
  }
}
