import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../workout/presentation/cubit/active_workout_cubit.dart';
import '../cubit/template_list_cubit.dart';
import '../widgets/template_card.dart';

/// The Routines tab — a library of reusable workout templates.
@RoutePage()
class RoutinesPage extends StatelessWidget {
  const RoutinesPage({super.key});

  void _openEditor(BuildContext context, [String? templateId]) {
    context.router.push(TemplateEditorRoute(templateId: templateId));
  }

  Future<void> _start(BuildContext context, String templateId) async {
    await context.read<ActiveWorkoutCubit>().startFromTemplate(templateId);
    if (context.mounted) context.router.push(const LiveWorkoutRoute());
  }

  Future<void> _quickStart(BuildContext context) async {
    await context.read<ActiveWorkoutCubit>().startQuickStart();
    if (context.mounted) context.router.push(const LiveWorkoutRoute());
  }

  Future<void> _confirmDelete(
      BuildContext context, String id, String title) async {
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
    if (confirmed == true && context.mounted) {
      context.read<TemplateListCubit>().delete(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider(
      create: (_) => getIt<TemplateListCubit>(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Routines')),
        floatingActionButton: BlocBuilder<TemplateListCubit, TemplateListState>(
          buildWhen: (a, b) => a.templates.isEmpty != b.templates.isEmpty,
          builder: (context, state) {
            // The welcome screen already offers "Create a routine", so the FAB
            // only appears once there's a list to add to.
            if (state.templates.isEmpty) return const SizedBox.shrink();
            return FloatingActionButton.extended(
              onPressed: () => _openEditor(context),
              backgroundColor: c.primary,
              foregroundColor: c.onPrimary,
              icon: const Icon(HugeIcons.strokeRoundedAdd01),
              label: const Text('New Routine'),
            );
          },
        ),
        body: BlocBuilder<TemplateListCubit, TemplateListState>(
          builder: (context, state) {
            final cubit = context.read<TemplateListCubit>();
            if (state.loading) {
              return Center(child: CircularProgressIndicator(color: c.primary));
            }
            if (state.templates.isEmpty) {
              return _RoutinesEmpty(
                onCreate: () => _openEditor(context),
                onQuickStart: () => _quickStart(context),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screen,
                AppSpacing.sm,
                AppSpacing.screen,
                // Clears the extended FAB so the last routine stays reachable.
                96,
              ),
              physics: const BouncingScrollPhysics(),
              itemCount: state.templates.length,
              separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, index) {
                final template = state.templates[index];
                return TemplateCard(
                  template: template,
                  exerciseCount: state.countFor(template.id),
                  onTap: () => _openEditor(context, template.id),
                  onStart: () => _start(context, template.id),
                  onDuplicate: () => cubit.duplicate(template.id),
                  onDelete: () =>
                      _confirmDelete(context, template.id, template.title),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// The first-run / empty landing for the Routines tab: a short welcome plus two
/// clear paths — build a reusable routine, or start a blank workout right now.
class _RoutinesEmpty extends StatelessWidget {
  const _RoutinesEmpty({required this.onCreate, required this.onQuickStart});

  final VoidCallback onCreate;
  final VoidCallback onQuickStart;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.lg,
              AppSpacing.screen,
              100,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Ready to train?',
                    textAlign: TextAlign.center,
                    style: context.text.bold28.copyWith(color: c.textPrimary),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Build a routine you can run on any day — or jump straight '
                    'into a workout and add exercises as you go.',
                    textAlign: TextAlign.center,
                    style:
                        context.text.regular15.copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  _OptionCard(
                    color: c.primary,
                    onColor: c.onPrimary,
                    icon: HugeIcons.strokeRoundedNoteEdit,
                    title: 'Create a routine',
                    subtitle:
                        'Plan your exercises and sets once, reuse them any day.',
                    onTap: onCreate,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _OptionCard(
                    color: c.accentBlue,
                    onColor: c.textPrimary,
                    icon: HugeIcons.strokeRoundedFlash,
                    title: 'Quick start',
                    subtitle: 'Begin a blank session and add exercises on the fly.',
                    onTap: onQuickStart,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A large tappable action card used on the empty Routines screen.
class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.color,
    required this.onColor,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final Color color;
  final Color onColor;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: AppRadii.rXl,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: onColor.withValues(alpha: 0.14),
                  borderRadius: AppRadii.rMd,
                ),
                child: Icon(icon, size: 24, color: onColor),
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.text.bold18.copyWith(color: onColor),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: context.text.regular13
                          .copyWith(color: onColor.withValues(alpha: 0.75)),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                HugeIcons.strokeRoundedArrowRight01,
                size: 20,
                color: onColor.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
