import 'package:flutter/material.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';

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
              ChoiceChip(
                label: const Text('All'),
                selected: category == null,
                onSelected: (_) => onCategory(null),
              ),
              for (final cat in MuscleCategory.values) ...[
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  label: Text(cat.label),
                  avatar: Icon(cat.icon, size: 16),
                  selected: category == cat,
                  onSelected: (_) => onCategory(cat),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        _ChipRow(
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Any equipment'),
                selected: equipment == null,
                onSelected: (_) => onEquipment(null),
              ),
              for (final eq in Equipment.values) ...[
                const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  label: Text(eq.label),
                  avatar: Icon(eq.icon, size: 16),
                  selected: equipment == eq,
                  onSelected: (_) => onEquipment(eq),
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
