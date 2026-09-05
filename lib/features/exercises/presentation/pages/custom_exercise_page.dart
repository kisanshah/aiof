import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/exercise_repository.dart';

/// Form to create a custom exercise (PRD 2.1). Adds an `isCustom` row that then
/// appears anywhere the catalog is used, including the routine picker.
@RoutePage()
class CustomExercisePage extends StatefulWidget {
  const CustomExercisePage({super.key});

  @override
  State<CustomExercisePage> createState() => _CustomExercisePageState();
}

class _CustomExercisePageState extends State<CustomExercisePage> {
  final _repository = getIt<ExerciseRepository>();
  final _nameController = TextEditingController();
  final _notesController = TextEditingController();

  Muscle? _muscle;
  Equipment _equipment = Equipment.barbell;
  bool _saving = false;

  bool get _valid => _nameController.text.trim().isNotEmpty && _muscle != null;

  @override
  void dispose() {
    _nameController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    await _repository.createCustom(
      name: _nameController.text,
      primaryMuscle: _muscle!,
      equipment: _equipment,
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
                  AppTextField(
                    controller: _nameController,
                    label: 'Name',
                    hint: 'e.g. Landmine Press',
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Target muscle',
                      style: AppTypography.label.copyWith(color: c.textSecondary)),
                  const SizedBox(height: AppSpacing.sm),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    color: c.surfaceSunken,
                    onTap: () async {
                      final picked = await showMuscleSheet(context, _muscle);
                      if (picked != null) setState(() => _muscle = picked);
                    },
                    child: Row(
                      children: [
                        Icon(
                          _muscle == null
                              ? HugeIcons.strokeRoundedTarget02
                              : _muscle!.category.icon,
                          size: 20,
                          color: _muscle == null ? c.textTertiary : c.primary,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            _muscle == null
                                ? 'Select a muscle'
                                : '${_muscle!.label}  ·  ${_muscle!.category.label}',
                            style: AppTypography.bodyLg.copyWith(
                              color: _muscle == null ? c.textTertiary : c.textPrimary,
                            ),
                          ),
                        ),
                        Icon(HugeIcons.strokeRoundedArrowDown01,
                            size: 18, color: c.textTertiary),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text('Equipment',
                      style: AppTypography.label.copyWith(color: c.textSecondary)),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: [
                      for (final eq in Equipment.values)
                        AppChip(
                          label: eq.label,
                          icon: eq.icon,
                          selected: _equipment == eq,
                          onTap: () => setState(() => _equipment = eq),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  AppTextField(
                    controller: _notesController,
                    label: 'Form notes (optional)',
                    hint: 'Cues to remember…',
                    maxLines: 4,
                    minLines: 3,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.screen),
              child: AppButton(
                label: 'Create exercise',
                icon: HugeIcons.strokeRoundedAdd01,
                loading: _saving,
                onPressed: _valid ? _save : null,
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
                        style: AppTypography.overline.copyWith(color: c.textTertiary),
                      ),
                    ),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final m in entry.value)
                          AppChip(
                            label: m.label,
                            selected: m == selected,
                            onTap: () => Navigator.of(context).pop(m),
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
