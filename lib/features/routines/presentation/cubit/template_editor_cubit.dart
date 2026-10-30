import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/enums/enums.dart';
import '../../data/template_repository.dart';
import '../../domain/template_models.dart';

/// Owns the in-memory [TemplateDraft] while editing. Mutations happen on the
/// draft directly; a monotonically increasing [TemplateEditorState.revision]
/// signals rebuilds. Nothing is persisted until [save].
@injectable
class TemplateEditorCubit extends Cubit<TemplateEditorState> {
  TemplateEditorCubit(this._repository)
      : super(const TemplateEditorState(loading: true));

  final TemplateRepository _repository;
  int _rev = 0;

  TemplateDraft get _draft => state.draft!;

  Future<void> load(String? templateId) async {
    final draft = templateId == null
        ? _repository.newDraft()
        : await _repository.loadDraft(templateId);
    emit(TemplateEditorState(draft: draft, revision: ++_rev, loading: false));
  }

  void _touch() => emit(state.copyWith(revision: ++_rev));

  // ── Template-level edits ────────────────────────────────────────────────
  void setTitle(String value) {
    _draft.title = value;
    _touch();
  }

  void setNotes(String value) {
    _draft.notes = value.trim().isEmpty ? null : value.trim();
  }

  void setSuggestedDays(Set<int> days) {
    _draft.suggestedDays = days;
    _touch();
  }

  // ── Exercise-level edits ────────────────────────────────────────────────
  void addExercises(List<Exercise> exercises) {
    for (final exercise in exercises) {
      _draft.exercises.add(
        TemplateExerciseDraft(
          id: _repository.newId(),
          exercise: exercise,
          tracking: TrackingType.defaultFor(exercise.equipment),
          // Start with a single set; "Add set" duplicates it.
          sets: [TemplateSetDraft(id: _repository.newId())],
        ),
      );
    }
    _touch();
  }

  /// Switches how an exercise is measured, clearing values that no longer apply.
  void setTracking(String exerciseDraftId, TrackingType type) {
    final exercise = _findExercise(exerciseDraftId);
    if (exercise == null || exercise.tracking == type) return;
    exercise.tracking = type;
    for (final s in exercise.sets) {
      if (!type.hasWeight) s.targetWeight = null;
      if (!type.hasReps) s.targetReps = null;
      if (!type.isTimed) s.targetSeconds = null;
    }
    _touch();
  }

  void removeExercise(String exerciseDraftId) {
    _draft.exercises.removeWhere((e) => e.id == exerciseDraftId);
    _touch();
  }

  void reorderExercises(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    final item = _draft.exercises.removeAt(oldIndex);
    _draft.exercises.insert(newIndex, item);
    _touch();
  }

  // ── Set-level edits ─────────────────────────────────────────────────────
  void addSet(String exerciseDraftId) {
    final exercise = _findExercise(exerciseDraftId);
    if (exercise == null) return;
    final last = exercise.sets.isNotEmpty ? exercise.sets.last : null;
    exercise.sets.add(
      TemplateSetDraft(
        id: _repository.newId(),
        setType: last?.setType ?? SetType.working,
        targetReps: last?.targetReps,
        targetWeight: last?.targetWeight,
        targetSeconds: last?.targetSeconds,
      ),
    );
    _touch();
  }

  void removeSet(String exerciseDraftId, String setId) {
    _findExercise(exerciseDraftId)?.sets.removeWhere((s) => s.id == setId);
    _touch();
  }

  void updateSetType(String exerciseDraftId, String setId, SetType type) {
    final set = _findSet(exerciseDraftId, setId);
    if (set == null) return;
    set.setType = type;
    _touch();
  }

  // Target reps/weight are owned by the row's text controllers, so these write
  // through without triggering a rebuild (avoids interrupting typing).
  void updateSetReps(String exerciseDraftId, String setId, int? reps) {
    _findSet(exerciseDraftId, setId)?.targetReps = reps;
  }

  void updateSetWeight(String exerciseDraftId, String setId, double? weight) {
    _findSet(exerciseDraftId, setId)?.targetWeight = weight;
  }

  void updateSetSeconds(String exerciseDraftId, String setId, int? seconds) {
    _findSet(exerciseDraftId, setId)?.targetSeconds = seconds;
  }

  Future<bool> save() async {
    if (!state.canSave) return false;
    emit(state.copyWith(saving: true));
    await _repository.saveDraft(_draft);
    emit(state.copyWith(saving: false));
    return true;
  }

  TemplateExerciseDraft? _findExercise(String id) {
    for (final e in _draft.exercises) {
      if (e.id == id) return e;
    }
    return null;
  }

  TemplateSetDraft? _findSet(String exerciseDraftId, String setId) {
    final exercise = _findExercise(exerciseDraftId);
    if (exercise == null) return null;
    for (final s in exercise.sets) {
      if (s.id == setId) return s;
    }
    return null;
  }
}

class TemplateEditorState extends Equatable {
  const TemplateEditorState({
    this.draft,
    this.revision = 0,
    this.saving = false,
    this.loading = false,
  });

  final TemplateDraft? draft;
  final int revision;
  final bool saving;
  final bool loading;

  bool get canSave =>
      draft != null &&
      draft!.title.trim().isNotEmpty &&
      draft!.exercises.isNotEmpty;

  TemplateEditorState copyWith({
    TemplateDraft? draft,
    int? revision,
    bool? saving,
    bool? loading,
  }) {
    return TemplateEditorState(
      draft: draft ?? this.draft,
      revision: revision ?? this.revision,
      saving: saving ?? this.saving,
      loading: loading ?? this.loading,
    );
  }

  @override
  List<Object?> get props => [revision, saving, loading];
}
