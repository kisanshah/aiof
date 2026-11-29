import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../exercises/data/exercise_repository.dart';
import '../cubit/template_editor_cubit.dart';
import '../widgets/editor_exercise_card.dart';

/// Create or edit a routine template (PRD 2.2). `templateId == null` starts a
/// fresh routine; otherwise the existing template is loaded for editing.
@RoutePage()
class TemplateEditorPage extends StatefulWidget {
  const TemplateEditorPage({super.key, this.templateId});

  final String? templateId;

  @override
  State<TemplateEditorPage> createState() => _TemplateEditorPageState();
}

class _TemplateEditorPageState extends State<TemplateEditorPage> {
  final TemplateEditorCubit _cubit = getIt<TemplateEditorCubit>();
  final ExerciseRepository _exerciseRepo = getIt<ExerciseRepository>();
  final TextEditingController _title = TextEditingController();
  final TextEditingController _notes = TextEditingController();
  bool _hydrated = false;

  @override
  void initState() {
    super.initState();
    _cubit.load(widget.templateId);
  }

  @override
  void dispose() {
    _cubit.close();
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _addExercises() async {
    final ids = await context.router.push<List<String>>(const ExercisePickerRoute());
    if (ids == null || ids.isEmpty) return;
    final rows = await _exerciseRepo.getByIds(ids);
    final byId = {for (final e in rows) e.id: e};
    final ordered = <Exercise>[
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
    _cubit.addExercises(ordered);
  }

  Future<void> _save() async {
    final ok = await _cubit.save();
    if (ok && mounted) context.router.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<TemplateEditorCubit, TemplateEditorState>(
        listenWhen: (a, b) => b.draft != null,
        listener: (context, state) {
          if (!_hydrated && state.draft != null) {
            _title.text = state.draft!.title;
            _notes.text = state.draft!.notes ?? '';
            _hydrated = true;
          }
        },
        builder: (context, state) {
          final draft = state.draft;
          return Scaffold(
            appBar: AppBar(
              title: Text(widget.templateId == null ? 'New Routine' : 'Edit Routine'),
            ),
            bottomNavigationBar: draft == null
                ? null
                : Container(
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
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: state.saving || !state.canSave ? null : _save,
                        icon: state.saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(HugeIcons.strokeRoundedTick02),
                        label: const Text('Save Routine'),
                      ),
                    ),
                  ),
            body: draft == null
                ? Center(child: CircularProgressIndicator(color: c.primary))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screen,
                      AppSpacing.lg,
                      AppSpacing.screen,
                      AppSpacing.huge,
                    ),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      TextField(
                        controller: _title,
                        textCapitalization: TextCapitalization.words,
                        onChanged: _cubit.setTitle,
                        decoration: const InputDecoration(
                          labelText: 'Routine name',
                          hintText: 'e.g. Push Day — Strength',
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text('Suggested days',
                          style: context.text.semibold13.copyWith(color: c.textSecondary)),
                      const SizedBox(height: 2),
                      Text(
                        'Optional — we\'ll remind you on these days',
                        style: context.text.regular13.copyWith(color: c.textTertiary),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      WeekdaySelector(
                        selected: draft.suggestedDays,
                        onChanged: _cubit.setSuggestedDays,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SectionHeader(
                        title: 'Exercises',
                        subtitle: draft.exercises.isEmpty
                            ? null
                            : '${draft.exercises.length} · ${draft.totalSets} sets',
                        trailing: draft.exercises.isEmpty
                            ? null
                            : TextButton.icon(
                                onPressed: _addExercises,
                                icon: Icon(HugeIcons.strokeRoundedAdd01,
                                    size: 18, color: c.primary),
                                label: Text('Add',
                                    style: context.text.semibold13.copyWith(color: c.primary)),
                              ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      if (draft.exercises.isEmpty)
                        _EmptyExercises(onAdd: _addExercises)
                      else ...[
                        ReorderableListView(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          buildDefaultDragHandles: false,
                          onReorderItem: (oldIndex, newIndex) =>
                              _cubit.reorderExercises(
                            oldIndex,
                            newIndex > oldIndex ? newIndex + 1 : newIndex,
                          ),
                          proxyDecorator: (child, index, animation) => Material(
                            color: Colors.transparent,
                            child: child,
                          ),
                          children: [
                            for (var i = 0; i < draft.exercises.length; i++)
                              Padding(
                                key: ValueKey(draft.exercises[i].id),
                                padding: const EdgeInsets.only(bottom: AppSpacing.md),
                                child: EditorExerciseCard(
                                  index: i,
                                  exercise: draft.exercises[i],
                                  onRemove: () =>
                                      _cubit.removeExercise(draft.exercises[i].id),
                                  onAddSet: () =>
                                      _cubit.addSet(draft.exercises[i].id),
                                  onSetType: (setId, type) => _cubit
                                      .updateSetType(draft.exercises[i].id, setId, type),
                                  onReps: (setId, reps) => _cubit
                                      .updateSetReps(draft.exercises[i].id, setId, reps),
                                  onWeight: (setId, weight) => _cubit
                                      .updateSetWeight(draft.exercises[i].id, setId, weight),
                                  onSeconds: (setId, seconds) => _cubit
                                      .updateSetSeconds(draft.exercises[i].id, setId, seconds),
                                  onDeleteSet: (setId) =>
                                      _cubit.removeSet(draft.exercises[i].id, setId),
                                ),
                              ),
                          ],
                        ),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _addExercises,
                            icon: const Icon(HugeIcons.strokeRoundedAdd01),
                            label: const Text('Add exercise'),
                          ),
                        ),
                      ],
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _EmptyExercises extends StatelessWidget {
  const _EmptyExercises({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppRadii.rLg,
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Icon(HugeIcons.strokeRoundedDumbbell01, size: 34, color: c.textTertiary),
          const SizedBox(height: AppSpacing.md),
          Text('No exercises yet',
              style: context.text.semibold16.copyWith(color: c.textPrimary)),
          const SizedBox(height: 4),
          Text(
            'Add exercises from the catalog to build this routine.',
            textAlign: TextAlign.center,
            style: context.text.regular13.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(HugeIcons.strokeRoundedAdd01),
            label: const Text('Add exercises'),
          ),
        ],
      ),
    );
  }
}
