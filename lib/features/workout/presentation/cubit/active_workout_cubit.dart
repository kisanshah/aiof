import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings.dart';
import '../../data/workout_repository.dart';
import '../../domain/active_models.dart';

/// Snapshot of the running rest countdown.
class RestState {
  const RestState({required this.remaining, required this.total});
  final Duration remaining;
  final Duration total;
  double get progress =>
      total.inSeconds == 0 ? 0 : remaining.inSeconds / total.inSeconds;
}

/// The global live-workout engine. Registered as a singleton so it survives
/// navigation (background persistence) and drives both the workout screen and
/// the floating mini-player. The ticking clock and rest countdown are exposed
/// as [ValueNotifier]s so only those widgets rebuild each second — the set list
/// rebuilds only on real data changes via [state].revision.
@lazySingleton
class ActiveWorkoutCubit extends Cubit<ActiveWorkoutState> {
  ActiveWorkoutCubit(this._repository, this._uuid, this._settings)
      : super(const ActiveWorkoutState()) {
    _settingsSub = _settings.watch().listen((s) {
      restDefaultSeconds = s.restTimerSeconds;
      autoStartRest = s.autoStartRestTimer;
      hapticsEnabled = s.hapticsEnabled;
    });
  }

  final WorkoutRepository _repository;
  final Uuid _uuid;
  final SettingsRepository _settings;

  final ValueNotifier<Duration> elapsed = ValueNotifier(Duration.zero);
  final ValueNotifier<RestState?> rest = ValueNotifier(null);

  int _rev = 0;

  /// Mirrors of the persisted preferences, kept in plain fields so the hot
  /// logging path never has to touch the database.
  int restDefaultSeconds = 90;
  bool autoStartRest = true;
  bool hapticsEnabled = true;

  StreamSubscription<AppSettings>? _settingsSub;
  Timer? _stopwatch;
  Timer? _restTimer;
  Timer? _persistDebounce;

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

  // ── Rest timer ──────────────────────────────────────────────────────────
  void startRest([Duration? total]) {
    final duration = total ?? Duration(seconds: restDefaultSeconds);
    _restTimer?.cancel();
    rest.value = RestState(remaining: duration, total: duration);
    _restTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final current = rest.value;
      if (current == null) {
        _restTimer?.cancel();
        return;
      }
      final next = current.remaining - const Duration(seconds: 1);
      if (next <= Duration.zero) {
        _restTimer?.cancel();
        rest.value = null;
        if (hapticsEnabled) HapticFeedback.heavyImpact();
      } else {
        rest.value = RestState(remaining: next, total: current.total);
      }
    });
  }

  void adjustRest(Duration delta) {
    final current = rest.value;
    if (current == null) {
      if (delta.isNegative) return;
      startRest(delta);
      return;
    }
    final remaining = current.remaining + delta;
    if (remaining <= Duration.zero) {
      skipRest();
    } else {
      rest.value = RestState(
        remaining: remaining,
        total: current.total + (delta.isNegative ? Duration.zero : delta),
      );
    }
  }

  void skipRest() {
    _restTimer?.cancel();
    rest.value = null;
  }

  void setRestDefault(int seconds) => restDefaultSeconds = seconds;

  // ── Set edits ───────────────────────────────────────────────────────────
  void toggleSetComplete(String exerciseId, String setId) {
    final exercise = _findExercise(exerciseId);
    if (exercise == null) return;
    final set = _setIn(exercise, setId);
    if (set == null) return;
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
    if (hapticsEnabled) HapticFeedback.mediumImpact();
    if (autoStartRest) startRest();
  }

  void setActualWeight(String exerciseId, String setId, double? weight) {
    final set = _findSet(exerciseId, setId);
    if (set == null) return;
    set.actualWeight = weight;
    _schedulePersist();
  }

  void setActualReps(String exerciseId, String setId, int? reps) {
    final set = _findSet(exerciseId, setId);
    if (set == null) return;
    set.actualReps = reps;
    _schedulePersist();
  }

  void setActualSeconds(String exerciseId, String setId, int? seconds) {
    final set = _findSet(exerciseId, setId);
    if (set == null) return;
    set.actualSeconds = seconds;
    _schedulePersist();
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
    _findExercise(exerciseId)?.sets.removeWhere((s) => s.id == setId);
    _touch();
  }

  // ── Exercise edits ──────────────────────────────────────────────────────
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
    skipRest();
    await _repository.finish(s);
    if (syncToPlan) await _repository.syncToPlan(s);
    _clear();
  }

  Future<void> discardActive() async {
    final s = state.session;
    if (s == null) return;
    _stopwatch?.cancel();
    skipRest();
    await _repository.discard(s);
    _clear();
  }

  void _clear() {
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
    _restTimer?.cancel();
    _persistDebounce?.cancel();
    _settingsSub?.cancel();
    elapsed.dispose();
    rest.dispose();
    return super.close();
  }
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
