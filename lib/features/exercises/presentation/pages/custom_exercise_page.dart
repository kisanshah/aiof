import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../cubit/exercise_catalog_cubit.dart';

/// Form to create a custom exercise (PRD 2.1). Adds an `isCustom` row that then
/// appears anywhere the catalog is used, including the routine picker.
@RoutePage()
class CustomExercisePage extends StatefulWidget {
  const CustomExercisePage({super.key});

  @override
  State<CustomExercisePage> createState() => _CustomExercisePageState();
}

class _CustomExercisePageState extends State<CustomExercisePage> {
  final _cubit = getIt<ExerciseCatalogCubit>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();

  Muscle? _muscle;
  Equipment _equipment = Equipment.barbell;
  TrackingType _tracking = TrackingType.weightReps;
  bool _saving = false;

  bool get _valid => _nameController.text.trim().isNotEmpty && _muscle != null;

  @override
  void dispose() {
    _cubit.close();
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    await _cubit.createCustom(
      name: _nameController.text,
      primaryMuscle: _muscle!,
      equipment: _equipment,
      tracking: _tracking,
      notes: _notesController.text,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('"${_nameController.text.trim()}" created')),
    );
    context.router.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('New Exercise')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screen),
                children: [
                  TextField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      hintText: 'e.g. Landmine Press',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Target muscle',
                      style: context.text.semibold13.copyWith(color: c.textSecondary)),
                  const SizedBox(height: AppSpacing.sm),
                  Material(
                    color: c.surfaceSunken,
                    borderRadius: AppRadii.rLg,
                    child: InkWell(
                      onTap: () async {
                        final picked = await showMuscleSheet(context, _muscle);
                        if (picked != null) setState(() => _muscle = picked);
                      },
                      borderRadius: AppRadii.rLg,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.rLg,
                          border: Border.all(color: c.border),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _muscle == null
                                  ? HugeIcons.strokeRoundedTarget02
                                  : _muscle!.category.icon,
                              size: 20,
                              color:
                                  _muscle == null ? c.textTertiary : c.primary,
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Text(
                                _muscle == null
                                    ? 'Select a muscle'
                                    : '${_muscle!.label}  ·  ${_muscle!.category.label}',
                                style: context.text.regular16.copyWith(
                                  color: _muscle == null
                                      ? c.textTertiary
                                      : c.textPrimary,
                                ),
                              ),
                            ),
                            Icon(HugeIcons.strokeRoundedArrowDown01,
                                size: 18, color: c.textTertiary),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Equipment',
                      style: context.text.semibold13.copyWith(color: c.textSecondary)),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final eq in Equipment.values)
                        ChoiceChip(
                          label: Text(eq.label),
                          avatar: Icon(eq.icon, size: 16),
                          selected: _equipment == eq,
                          onSelected: (_) =>
                              setState(() => _equipment = eq),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Tracking',
                      style: context.text.semibold13
                          .copyWith(color: c.textSecondary)),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final t in TrackingType.values)
                        ChoiceChip(
                          label: Text(t.label),
                          selected: _tracking == t,
                          onSelected: (_) => setState(() => _tracking = t),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  TextField(
                    controller: _notesController,
                    maxLines: 4,
                    minLines: 3,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Form notes (optional)',
                      hintText: 'Cues to remember…',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: SizedBox(
                width: double.infinity,
                child: _saving
                    ? const FilledButton(
                        onPressed: null,
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: _valid ? _save : null,
                        icon: const Icon(HugeIcons.strokeRoundedAdd01),
                        label: const Text('Create exercise'),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Single-select muscle picker grouped by category.
Future<Muscle?> showMuscleSheet(BuildContext context, Muscle? selected) {
  return showAppBottomSheet<Muscle>(
    context,
    builder: (context) {
      final c = context.colors;
      final byCategory = <MuscleCategory, List<Muscle>>{};
      for (final m in Muscle.values) {
        byCategory.putIfAbsent(m.category, () => []).add(m);
      }
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (context, controller) => Column(
          children: [
            const SheetHandle(),
            SheetHeader(
              title: 'Select muscle',
              onClose: () => Navigator.of(context).pop(),
            ),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xxxl),
                children: [
                  for (final entry in byCategory.entries) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                      child: Text(
                        entry.key.label.toUpperCase(),
                        style: context.text.overline.copyWith(color: c.textTertiary),
                      ),
                    ),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final m in entry.value)
                          ChoiceChip(
                            label: Text(m.label),
                            selected: m == selected,
                            onSelected: (_) => Navigator.of(context).pop(m),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}
