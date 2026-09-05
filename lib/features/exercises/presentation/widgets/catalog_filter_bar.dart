import 'package:flutter/material.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';

/// Two horizontally-scrollable chip rows: muscle categories and equipment.
/// A null selection means "All".
class CatalogFilterBar extends StatelessWidget {
  const CatalogFilterBar({
    super.key,
    required this.category,
    required this.equipment,
    required this.onCategory,
    required this.onEquipment,
  });

  final MuscleCategory? category;
  final Equipment? equipment;
  final ValueChanged<MuscleCategory?> onCategory;
  final ValueChanged<Equipment?> onEquipment;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _ChipRow(
          child: Row(
            children: [
              AppChip(
                label: 'All',
                selected: category == null,
                onTap: () => onCategory(null),
              ),
              for (final cat in MuscleCategory.values) ...[
                const SizedBox(width: AppSpacing.sm),
                AppChip(
                  label: cat.label,
                  icon: cat.icon,
                  selected: category == cat,
                  onTap: () => onCategory(cat),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _ChipRow(
          child: Row(
            children: [
              AppChip(
                label: 'Any equipment',
                selected: equipment == null,
                onTap: () => onEquipment(null),
              ),
              for (final eq in Equipment.values) ...[
                const SizedBox(width: AppSpacing.sm),
                AppChip(
                  label: eq.label,
                  icon: eq.icon,
                  selected: equipment == eq,
                  onTap: () => onEquipment(eq),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ChipRow extends StatelessWidget {
  const _ChipRow({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screen),
      physics: const BouncingScrollPhysics(),
      child: child,
    );
  }
}
