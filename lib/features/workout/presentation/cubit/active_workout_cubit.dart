import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/settings/settings.dart';
import '../../data/workout_repository.dart';
import '../../domain/active_models.dart';

/// The global live-workout engine. Registered as a singleton so it survives
/// navigation (background persistence) and drives both the workout screen and
/// the floating mini-player. The ticking clock is exposed as a [ValueNotifier]
/// so only the clock widgets rebuild each second — the set list rebuilds only
/// on real data changes via [state].revision.
@lazySingleton
class ActiveWorkoutCubit extends Cubit<ActiveWorkoutState> {
  ActiveWorkoutCubit(
    this._repository,
    this._uuid,
    this._settings, [
    HapticService? haptics,
  ])  : _haptics = haptics ?? HapticService(),
        super(const ActiveWorkoutState()) {
    _settingsSub = _settings.watch().listen((s) {
      hapticsEnabled = s.hapticsEnabled;
    });
  }

  final WorkoutRepository _repository;
  final Uuid _uuid;
  final SettingsRepository _settings;
  final HapticService _haptics;

  final ValueNotifier<Duration> elapsed = ValueNotifier(Duration.zero);

  /// Bumped whenever a typed actual changes. Typing must not rebuild the set
  /// list (it would fight the text fields), but the bottom action bar still has
  /// to re-read the current set to refresh its summary and enabled state — so
  /// it listens to this instead, the same way the clock listens to [elapsed].
  final ValueNotifier<int> inputRevision = ValueNotifier(0);

  /// The in-progress hold, for timed exercises. Lives here rather than in the
  /// row so it keeps running when the workout is minimised, and only one set
  /// can be timed at once.
  final ValueNotifier<SetTimerState?> setTimer = ValueNotifier(null);

  int _rev = 0;

  /// Mirror of the persisted preference, kept in a plain field so the hot
  /// logging path never has to touch the database.
  bool hapticsEnabled = true;

  StreamSubscription<AppSettings>? _settingsSub;
  Timer? _stopwatch;
  Timer? _persistDebounce;
  Timer? _setTimerTicker;
  int? _setTimerStartedAt;

  ActiveSession? get session => state.session;

  // ── Lifecycle ───────────────────────────────────────────────────────────
  Future<void> restore() async {
    final restored = await _repository.restoreActive();
    if (restored == null || restored.status != SessionStatus.active) {
      emit(const ActiveWorkoutState());
      return;
    }
    if (_isStale(restored)) {
      if (restored.completedSetCount == 0) {
        await _repository.discard(restored);
        emit(const ActiveWorkoutState());
      } else {
        emit(ActiveWorkoutState(staleSession: restored));
      }
      return;
    }
    _attach(restored);
  }

  Future<void> startFromTemplate(String templateId) async {
    _attach(await _repository.startFromTemplate(templateId));
  }

  Future<void> startQuickStart() async {
    _attach(await _repository.startQuickStart());
  }

  void _attach(ActiveSession s) {
    emit(ActiveWorkoutState(session: s, revision: ++_rev));
    _startStopwatch();
  }

  // ── Stale recovery ──────────────────────────────────────────────────────
  bool _isStale(ActiveSession s) {
    final now = DateTime.now();
    final start = DateTime.fromMillisecondsSinceEpoch(s.startedAt);
    final overTwelveHours = now.difference(start).inHours >= 12;
    final crossedMidnight = now.year != start.year ||
        now.month != start.month ||
        now.day != start.day;
    return overTwelveHours || crossedMidnight;
  }

  Future<void> resolveStaleSave() async {
    final s = state.staleSession;
    if (s == null) return;
    await _repository.finish(s, completedAt: s.lastCompletedAt ?? s.startedAt);
    emit(const ActiveWorkoutState());
  }

  Future<void> resolveStaleDiscard() async {
    final s = state.staleSession;
    if (s == null) return;
    await _repository.discard(s);
    emit(const ActiveWorkoutState());
  }

  // ── Stopwatch ───────────────────────────────────────────────────────────
  void _startStopwatch() {
    _stopwatch?.cancel();
    _tickElapsed();
    _stopwatch =
        Timer.periodic(const Duration(seconds: 1), (_) => _tickElapsed());
  }

  void _tickElapsed() {
    final s = state.session;
    if (s == null) return;
    elapsed.value = Duration(
      milliseconds: DateTime.now().millisecondsSinceEpoch - s.startedAt,
    );
  }

  // ── Set edits ───────────────────────────────────────────────────────────
  void toggleSetComplete(String exerciseId, String setId) {
    final exercise = _findExercise(exerciseId);
    if (exercise == null) return;
    final set = _setIn(exercise, setId);
    if (set == null) return;
    // Ticking off a set that is still being timed banks the hold first.
    if (setTimer.value?.setId == setId) stopSetTimer();
    if (set.isCompleted) {
      set.isCompleted = false;
      set.completedAt = null;
    } else {
      // Validation: don't complete a set with no inputs for its tracking mode.
      if (!set.isLoggable(exercise.tracking)) return;
      _markComplete(set);
    }
    _touch();
  }

  /// Completes the current set (the first incomplete one) and lets the pointer
  /// advance to the next — driven by the bottom-bar "Complete set" button.
  void completeCurrentSet() {
    final session = state.session;
    final exercise = session?.currentExercise;
    final set = session?.currentSet;
    if (exercise == null || set == null) return;
    if (setTimer.value?.setId == set.id) stopSetTimer();
    if (!set.isLoggable(exercise.tracking)) return;
    _markComplete(set);
    _touch();
  }

  /// Ghost-text commit: adopt the planned values when nothing was typed, then
  /// mark done, fire haptics and auto-start rest.
  void _markComplete(ActiveSet set) {
    set.actualWeight ??= set.targetWeight;
    set.actualReps ??= set.targetReps;
    set.actualSeconds ??= set.targetSeconds;
    set.isCompleted = true;
    set.completedAt = DateTime.now().millisecondsSinceEpoch;
    if (hapticsEnabled) _haptics.mediumImpact();
  }

  void setActualWeight(String exerciseId, String setId, double? weight) {
    final set = _findSet(exerciseId, setId);
    if (set == null) return;
    set.actualWeight = weight;
    _inputChanged();
  }

  void setActualReps(String exerciseId, String setId, int? reps) {
    final set = _findSet(exerciseId, setId);
    if (set == null) return;
    set.actualReps = reps;
    _inputChanged();
  }

  void setActualSeconds(String exerciseId, String setId, int? seconds) {
    final set = _findSet(exerciseId, setId);
    if (set == null) return;
    set.actualSeconds = seconds;
    _inputChanged();
  }

  void _inputChanged() {
    inputRevision.value++;
    _schedulePersist();
  }

  // ── Set timer (timed exercises) ─────────────────────────────────────────
  /// Times a hold in-app so the user never has to reach for a stopwatch. With
  /// a planned duration it counts down and banks the set on its own at zero;
  /// without one it counts up until stopped.
  void startSetTimer(String exerciseId, String setId) {
    final exercise = _findExercise(exerciseId);
    final set = exercise == null ? null : _setIn(exercise, setId);
    if (exercise == null || set == null || !exercise.tracking.isTimed) return;

    // Whatever was already running belongs to another set — bank it first
    // rather than throwing the elapsed time away.
    stopSetTimer();

    _setTimerStartedAt = DateTime.now().millisecondsSinceEpoch;
    setTimer.value = SetTimerState(
      exerciseId: exerciseId,
      setId: setId,
      elapsed: 0,
      target: set.targetSeconds,
    );
    _setTimerTicker?.cancel();
    _setTimerTicker = Timer.periodic(
      const Duration(milliseconds: 200),
      (_) => _tickSetTimer(),
    );
  }

  /// Stops the running hold and records what was actually held — which may be
  /// longer than the plan. Meeting the planned duration ticks the set off;
  /// stopping short records the time and leaves completion to the user.
  void stopSetTimer() {
    final running = setTimer.value;
    if (running == null) return;
    _recordSetTimer(
      running,
      running.elapsed,
      complete: running.reachedTarget,
    );
  }

  /// Drops the hold without recording anything (a false start).
  void cancelSetTimer() => _clearSetTimer();

  void _tickSetTimer() {
    final running = setTimer.value;
    final startedAt = _setTimerStartedAt;
    if (running == null || startedAt == null) return;

    // Derived from wall-clock timestamps, not an incrementing counter, so a
    // backgrounded app (where timers stop firing) still reports the real hold.
    final elapsed =
        (DateTime.now().millisecondsSinceEpoch - startedAt) ~/ 1000;
    if (elapsed == running.elapsed) return;

    // A planned duration is a goal, not a ceiling — buzz once on reaching it
    // (the cue you need when you can't look at the screen) and keep counting,
    // so holding past the plan is what gets recorded.
    final target = running.target;
    final justReached =
        target != null && !running.reachedTarget && elapsed >= target;
    if (justReached && hapticsEnabled) _haptics.mediumImpact();

    setTimer.value = running.copyWith(
      elapsed: elapsed,
      reachedTarget: running.reachedTarget || justReached,
    );
  }

  void _recordSetTimer(
    SetTimerState running,
    int seconds, {
    required bool complete,
  }) {
    _clearSetTimer();
    if (seconds <= 0) return;
    final exercise = _findExercise(running.exerciseId);
    final set = exercise == null ? null : _setIn(exercise, running.setId);
    if (exercise == null || set == null) return;
    set.actualSeconds = seconds;
    if (complete && !set.isCompleted) _markComplete(set);
    // Emits, so the row picks the recorded value up into its field.
    _touch();
  }

  void _clearSetTimer() {
    _setTimerTicker?.cancel();
    _setTimerTicker = null;
    _setTimerStartedAt = null;
    setTimer.value = null;
  }

  void setSetType(String exerciseId, String setId, SetType type) {
    final set = _findSet(exerciseId, setId);
    if (set == null) return;
    set.setType = type;
    _touch();
  }

  void addSet(String exerciseId) {
    final exercise = _findExercise(exerciseId);
    if (exercise == null) return;
    final last = exercise.sets.isNotEmpty ? exercise.sets.last : null;
    exercise.sets.add(
      ActiveSet(
        id: _uuid.v4(),
        setType: last?.setType ?? SetType.working,
        // Carry the previous set's values forward as the new target (ghost),
        // preferring what was actually logged over the original plan.
        targetReps: last?.effectiveReps,
        targetWeight: last?.effectiveWeight,
        targetSeconds: last?.effectiveSeconds,
      ),
    );
    _touch();
  }

  void removeSet(String exerciseId, String setId) {
    if (setTimer.value?.setId == setId) cancelSetTimer();
    _findExercise(exerciseId)?.sets.removeWhere((s) => s.id == setId);
    _touch();
  }

  // ── Exercise edits ──────────────────────────────────────────────────────
  Future<void> addExercisesByIds(List<String> ids) async {
    final rows = await _repository.getExercisesByIds(ids);
    if (rows.isNotEmpty && !isClosed) addExercises(rows);
  }

  void addExercises(List<Exercise> exercises) {
    final s = state.session;
    if (s == null) return;
    for (final e in exercises) {
      s.exercises.add(
        ActiveExercise(
          id: _uuid.v4(),
          sourceExerciseId: e.id,
          name: e.name,
          primaryMuscle: e.primaryMuscle,
          secondaryMuscles: e.secondaryMuscles,
          equipment: e.equipment,
          tracking: e.tracking,
          sets: [ActiveSet(id: _uuid.v4())],
        ),
      );
    }
    _touch();
  }

  void removeExercise(String exerciseId) {
    if (setTimer.value?.exerciseId == exerciseId) cancelSetTimer();
    state.session?.exercises.removeWhere((e) => e.id == exerciseId);
    _touch();
  }

  void reorderExercises(int oldIndex, int newIndex) {
    final list = state.session?.exercises;
    if (list == null) return;
    if (newIndex > oldIndex) newIndex -= 1;
    list.insert(newIndex, list.removeAt(oldIndex));
    _touch();
  }

  /// Live substitution — swaps the exercise identity in the snapshot only,
  /// keeping the planned set structure.
  Future<void> substituteExerciseById(
      String exerciseId, String replacementId) async {
    final rows = await _repository.getExercisesByIds([replacementId]);
    if (rows.isNotEmpty && !isClosed) {
      substituteExercise(exerciseId, rows.first);
    }
  }

  void substituteExercise(String exerciseId, Exercise replacement) {
    final exercise = _findExercise(exerciseId);
    if (exercise == null) return;
    exercise.sourceExerciseId = replacement.id;
    exercise.name = replacement.name;
    exercise.primaryMuscle = replacement.primaryMuscle;
    exercise.secondaryMuscles = replacement.secondaryMuscles;
    exercise.equipment = replacement.equipment;
    exercise.tracking = replacement.tracking;
    _touch();
  }

  // ── Completion ──────────────────────────────────────────────────────────
  Future<void> finish({bool syncToPlan = false}) async {
    final s = state.session;
    if (s == null) return;
    _stopwatch?.cancel();
    await _repository.finish(s);
    if (syncToPlan) await _repository.syncToPlan(s);
    _clear();
  }

  Future<void> discardActive() async {
    final s = state.session;
    if (s == null) return;
    _stopwatch?.cancel();
    await _repository.discard(s);
    _clear();
  }

  void _clear() {
    _clearSetTimer();
    elapsed.value = Duration.zero;
    emit(const ActiveWorkoutState());
  }

  // ── Persistence ─────────────────────────────────────────────────────────
  void _touch() {
    emit(state.copyWith(revision: ++_rev));
    _schedulePersist();
  }

  void _schedulePersist() {
    _persistDebounce?.cancel();
    _persistDebounce = Timer(const Duration(milliseconds: 400), () {
      final s = state.session;
      if (s != null) _repository.persist(s);
    });
  }

  // ── Lookups ─────────────────────────────────────────────────────────────
  ActiveExercise? _findExercise(String id) {
    for (final e in state.session?.exercises ?? const <ActiveExercise>[]) {
      if (e.id == id) return e;
    }
    return null;
  }

  ActiveSet? _findSet(String exerciseId, String setId) {
    final exercise = _findExercise(exerciseId);
    if (exercise == null) return null;
    return _setIn(exercise, setId);
  }

  ActiveSet? _setIn(ActiveExercise exercise, String setId) {
    for (final s in exercise.sets) {
      if (s.id == setId) return s;
    }
    return null;
  }

  @override
  Future<void> close() {
    _stopwatch?.cancel();
    _persistDebounce?.cancel();
    _setTimerTicker?.cancel();
    _settingsSub?.cancel();
    elapsed.dispose();
    inputRevision.dispose();
    setTimer.dispose();
    return super.close();
  }
}

/// A hold in progress on one timed set.
class SetTimerState {
  const SetTimerState({
    required this.exerciseId,
    required this.setId,
    required this.elapsed,
    this.target,
    this.reachedTarget = false,
  });

  final String exerciseId;
  final String setId;

  /// Seconds held so far.
  final int elapsed;

  /// The planned hold, when there is one — makes this a countdown.
  final int? target;

  /// Whether the planned duration has been passed. The hold keeps running in
  /// overtime; this only changes what's displayed and whether stopping counts
  /// the set as done.
  final bool reachedTarget;

  /// Counts down only until the plan is met, then switches to the running total.
  bool get isCountdown => target != null && !reachedTarget;

  /// Seconds left of a planned hold, floored at zero.
  int get remaining => target == null ? 0 : math.max(0, target! - elapsed);

  /// Seconds held beyond the plan.
  int get overtime => target == null ? 0 : math.max(0, elapsed - target!);

  /// How far through a planned hold, for the progress bar.
  double get progress =>
      target == null || target! <= 0 ? 0 : (elapsed / target!).clamp(0.0, 1.0);

  SetTimerState copyWith({int? elapsed, bool? reachedTarget}) => SetTimerState(
        exerciseId: exerciseId,
        setId: setId,
        elapsed: elapsed ?? this.elapsed,
        target: target,
        reachedTarget: reachedTarget ?? this.reachedTarget,
      );
}

class ActiveWorkoutState extends Equatable {
  const ActiveWorkoutState({
    this.session,
    this.staleSession,
    this.revision = 0,
  });

  final ActiveSession? session;
  final ActiveSession? staleSession;
  final int revision;

  bool get hasActive =>
      session != null && session!.status == SessionStatus.active;

  ActiveWorkoutState copyWith({
    ActiveSession? session,
    ActiveSession? staleSession,
    int? revision,
  }) {
    return ActiveWorkoutState(
      session: session ?? this.session,
      staleSession: staleSession ?? this.staleSession,
      revision: revision ?? this.revision,
    );
  }

  @override
  List<Object?> get props => [session?.id, staleSession?.id, revision];
}
