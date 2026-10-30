import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../workout/presentation/cubit/active_workout_cubit.dart';
import '../cubit/template_list_cubit.dart';
import '../widgets/template_card.dart';

/// The Routines tab — a library of reusable workout templates.
@RoutePage()
class RoutinesPage extends StatefulWidget {
  const RoutinesPage({super.key});

  @override
  State<RoutinesPage> createState() => _RoutinesPageState();
}

class _RoutinesPageState extends State<RoutinesPage> {
  final TemplateListCubit _cubit = getIt<TemplateListCubit>();

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _openEditor([String? templateId]) {
    context.router.push(TemplateEditorRoute(templateId: templateId));
  }

  Future<void> _start(String templateId) async {
    await getIt<ActiveWorkoutCubit>().startFromTemplate(templateId);
    if (mounted) context.router.push(const LiveWorkoutRoute());
  }

  Future<void> _confirmDelete(String id, String title) async {
    final c = context.colors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete routine?'),
        content: Text('"$title" will be permanently removed. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Cancel', style: TextStyle(color: c.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Delete', style: TextStyle(color: c.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) _cubit.delete(id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(title: const Text('Routines')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _openEditor(),
          backgroundColor: c.primary,
          foregroundColor: c.onPrimary,
          icon: const Icon(HugeIcons.strokeRoundedAdd01),
          label: const Text('New Routine'),
        ),
        body: BlocBuilder<TemplateListCubit, TemplateListState>(
          builder: (context, state) {
            if (state.loading) {
              return Center(child: CircularProgressIndicator(color: c.primary));
            }
            if (state.templates.isEmpty) {
              return EmptyState(
                icon: HugeIcons.strokeRoundedNoteEdit,
                title: 'No routines yet',
                message: 'Build a reusable workout plan you can start any day.',
                action: FilledButton.icon(
                  onPressed: () => _openEditor(),
                  icon: const Icon(HugeIcons.strokeRoundedAdd01),
                  label: const Text('Create your first routine'),
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                100,
              ),
              physics: const BouncingScrollPhysics(),
              itemCount: state.templates.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final template = state.templates[index];
                return TemplateCard(
                  template: template,
                  exerciseCount: state.countFor(template.id),
                  onTap: () => _openEditor(template.id),
                  onStart: () => _start(template.id),
                  onDuplicate: () => _cubit.duplicate(template.id),
                  onDelete: () => _confirmDelete(template.id, template.title),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
