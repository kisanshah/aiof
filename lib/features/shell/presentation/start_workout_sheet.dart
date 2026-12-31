import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../core/di/injection.dart';
import '../../../core/router/app_router.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../routines/presentation/cubit/template_list_cubit.dart';
import '../../workout/presentation/cubit/active_workout_cubit.dart';

/// Entry point for starting a workout: Quick Start (blank) or From a routine
/// (deep-cloned snapshot). Navigates to the live workout screen.
Future<void> showStartWorkoutSheet(BuildContext context) {
  return showAppBottomSheet(
    context,
    isScrollControlled: false,
    builder: (sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            SheetHeader(
              title: 'Start a workout',
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            _StartOption(
              icon: HugeIcons.strokeRoundedFlash,
              title: 'Quick Start',
              subtitle: 'Begin a blank session and add exercises on the fly',
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await getIt<ActiveWorkoutCubit>().startQuickStart();
                if (context.mounted) {
                  context.router.push(const LiveWorkoutRoute());
                }
              },
            ),
            _StartOption(
              icon: HugeIcons.strokeRoundedNote01,
              title: 'From a routine',
              subtitle: 'Clone one of your templates into a live session',
              onTap: () async {
                Navigator.of(sheetContext).pop();
                await _pickRoutine(context);
              },
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      );
    },
  );
}

Future<void> _pickRoutine(BuildContext context) async {
  final listCubit = getIt<TemplateListCubit>();
  final state = listCubit.state.loading
      ? await listCubit.stream.firstWhere((s) => !s.loading)
      : listCubit.state;
  final templates = state.templates;
  await listCubit.close();
  if (!context.mounted) return;
  if (templates.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No routines yet — create one first.')),
    );
    return;
  }
  await showAppBottomSheet(
    context,
    builder: (sheetContext) {
      final c = sheetContext.colors;
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        builder: (context, controller) => Column(
          children: [
            const SheetHandle(),
            SheetHeader(
              title: 'Choose a routine',
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            Expanded(
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen, 0, AppSpacing.screen, AppSpacing.xxxl),
                itemCount: templates.length,
                separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, i) {
                  final t = templates[i];
                  return Material(
                    color: c.surface,
                    borderRadius: AppRadii.rLg,
                    child: InkWell(
                      onTap: () async {
                        Navigator.of(sheetContext).pop();
                        await getIt<ActiveWorkoutCubit>()
                            .startFromTemplate(t.id);
                        if (context.mounted) {
                          context.router.push(const LiveWorkoutRoute());
                        }
                      },
                      borderRadius: AppRadii.rLg,
                      child: Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: BoxDecoration(
                          borderRadius: AppRadii.rLg,
                          border: Border.all(color: c.border),
                        ),
                        child: Row(
                          children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                              color: c.primarySoft, borderRadius: AppRadii.rMd),
                          child: Icon(HugeIcons.strokeRoundedNote01,
                              color: c.primary, size: 20),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.text.semibold16
                                  .copyWith(color: c.textPrimary)),
                        ),
                            Icon(HugeIcons.strokeRoundedPlay,
                                color: c.primary, size: 22),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _StartOption extends StatelessWidget {
  const _StartOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListTile(
      onTap: onTap,
      contentPadding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: 4),
      leading: Container(
        width: 44,
        height: 44,
        decoration:
            BoxDecoration(color: c.primarySoft, borderRadius: AppRadii.rMd),
        child: Icon(icon, color: c.primary, size: 22),
      ),
      title: Text(title, style: context.text.semibold16.copyWith(color: c.textPrimary)),
      subtitle: Text(subtitle,
          style: context.text.regular13.copyWith(color: c.textSecondary)),
      trailing: Icon(HugeIcons.strokeRoundedArrowRight01, size: 18, color: c.textTertiary),
    );
  }
}
