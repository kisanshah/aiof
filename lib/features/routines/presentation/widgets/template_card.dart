import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';

/// A routine template summary card for the Routines list.
class TemplateCard extends StatelessWidget {
  const TemplateCard({
    super.key,
    required this.template,
    required this.exerciseCount,
    required this.onTap,
    required this.onStart,
    required this.onDuplicate,
    required this.onDelete,
  });

  final RoutineTemplate template;
  final int exerciseCount;
  final VoidCallback onTap;
  final VoidCallback onStart;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = template.suggestedDays.toSet();
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: AppRadii.rXl,
        boxShadow: AppElevation.level1(c, dark: context.isDark),
      ),
      child: Material(
        color: c.surface,
        borderRadius: AppRadii.rXl,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: () => _showActions(context),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        template.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            context.text.bold16.copyWith(color: c.textPrimary),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '$exerciseCount exercise${exerciseCount == 1 ? '' : 's'}',
                        style: context.text.regular13
                            .copyWith(color: c.textSecondary),
                      ),
                      if (days.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        _DayStrip(selected: days),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Material(
                  color: c.primary,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onStart,
                    child: Padding(
                      padding: const EdgeInsets.all(11),
                      child: Icon(HugeIcons.strokeRoundedPlay,
                          size: 20, color: c.onPrimary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showActions(BuildContext context) {
    showAppBottomSheet(
      context,
      isScrollControlled: false,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              const SizedBox(height: AppSpacing.sm),
              _ActionTile(
                icon: HugeIcons.strokeRoundedCopy01,
                label: 'Duplicate',
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onDuplicate();
                },
              ),
              _ActionTile(
                icon: HugeIcons.strokeRoundedDelete02,
                label: 'Delete',
                destructive: true,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onDelete();
                },
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        );
      },
    );
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.selected});
  final Set<int> selected;

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(7, (i) {
        final on = selected.contains(i + 1);
        return Container(
          margin: const EdgeInsets.only(left: 3),
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: on ? c.primary : c.surfaceSunken,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            _labels[i],
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: on ? c.onPrimary : c.textTertiary,
            ),
          ),
        );
      }),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = destructive ? c.danger : c.textPrimary;
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: color, size: 22),
      title: Text(label, style: context.text.semibold16.copyWith(color: color)),
    );
  }
}
