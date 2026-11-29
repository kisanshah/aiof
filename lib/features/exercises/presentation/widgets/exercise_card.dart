import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/theme/theme.dart';

/// A single exercise row: category glyph, name, muscle + equipment meta, and an
/// optional trailing widget (chevron, selection check, etc.).
class ExerciseCard extends StatelessWidget {
  const ExerciseCard({
    super.key,
    required this.exercise,
    this.onTap,
    this.trailing,
    this.selected = false,
  });

  final Exercise exercise;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.primarySoft : c.surface,
      borderRadius: AppRadii.rLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rLg,
        splashColor: c.primary.withValues(alpha: 0.06),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rLg,
            border: Border.all(color: selected ? c.primary : c.border),
          ),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: selected ? c.primary : c.surfaceSunken,
                  borderRadius: AppRadii.rMd,
                ),
                child: Icon(
                  exercise.category.icon,
                  size: 22,
                  color: selected ? c.onPrimary : c.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            exercise.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.semibold16.copyWith(color: c.textPrimary),
                          ),
                        ),
                        if (exercise.isCustom) ...[
                          const SizedBox(width: 6),
                          _CustomBadge(color: c.primary, soft: c.primarySoft),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(HugeIcons.strokeRoundedTarget02,
                            size: 13, color: c.textTertiary),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            exercise.primaryMuscle.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.medium12.copyWith(color: c.textSecondary),
                          ),
                        ),
                        Text('  ·  ',
                            style: context.text.medium12.copyWith(color: c.textTertiary)),
                        Icon(exercise.equipment.icon, size: 13, color: c.textTertiary),
                        const SizedBox(width: 4),
                        Text(
                          exercise.equipment.label,
                          style: context.text.medium12.copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.sm),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CustomBadge extends StatelessWidget {
  const _CustomBadge({required this.color, required this.soft});
  final Color color;
  final Color soft;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(color: soft, borderRadius: AppRadii.rSm),
      child: Text(
        'CUSTOM',
        style: context.text.overline.copyWith(color: color, fontSize: 9),
      ),
    );
  }
}
