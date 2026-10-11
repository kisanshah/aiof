import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// A pill-shaped, selectable filter chip with an optional leading icon.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = selected ? c.primary : c.surface;
    final fg = selected ? c.onPrimary : c.textSecondary;
    final borderColor = selected ? c.primary : c.border;

    return Material(
      color: bg,
      borderRadius: AppRadii.rPill,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rPill,
        splashColor: c.primary.withValues(alpha: 0.1),
        child: AnimatedContainer(
          duration: AppMotion.fast,
          curve: AppMotion.standard,
          padding: EdgeInsets.symmetric(
            horizontal: icon != null ? AppSpacing.md : AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rPill,
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: AppTypography.label.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
