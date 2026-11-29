import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../theme/theme.dart';

/// Groups tiles into one bordered card with hairline dividers between them —
/// the iOS "inset grouped" pattern the Settings screens are built from.
class AppTileGroup extends StatelessWidget {
  const AppTileGroup({super.key, required this.children, this.header});

  final List<Widget> children;
  final String? header;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (header != null) ...[
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.xs,
              bottom: AppSpacing.sm,
            ),
            child: Text(
              header!.toUpperCase(),
              style: context.text.overline.copyWith(color: c.textTertiary),
            ),
          ),
        ],
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: AppRadii.rLg,
            border: Border.all(color: c.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: AppSpacing.lg),
                    child: Divider(height: 1, color: c.border),
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// A settings row: leading tinted icon, title, optional subtitle, and a
/// trailing value or chevron.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.value,
    this.trailing,
    this.onTap,
    this.showChevron = true,
    this.destructive = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;

  /// Right-aligned secondary text (e.g. the current setting).
  final String? value;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = destructive ? c.danger : (iconColor ?? c.primary);
    final titleColor = destructive ? c.danger : c.textPrimary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        splashColor: c.primary.withValues(alpha: 0.06),
        highlightColor: c.primary.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: AppRadii.rSm,
                  ),
                  child: Icon(icon, size: 18, color: accent),
                ),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.text.semibold16.copyWith(color: titleColor),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: context.text.regular13
                            .copyWith(color: c.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Text(
                  value!,
                  style: context.text.regular14.copyWith(color: c.textSecondary),
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(width: AppSpacing.sm),
                trailing!,
              ] else if (onTap != null && showChevron) ...[
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  HugeIcons.strokeRoundedArrowRight01,
                  size: 18,
                  color: c.textTertiary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A settings row whose trailing control is a [Switch]. Tapping anywhere on
/// the row toggles it, which is the behaviour users expect from a settings list.
class AppSwitchTile extends StatelessWidget {
  const AppSwitchTile({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final active = enabled && onChanged != null;
    return Opacity(
      opacity: active ? 1 : 0.5,
      child: AppListTile(
        title: title,
        subtitle: subtitle,
        icon: icon,
        iconColor: iconColor,
        showChevron: false,
        onTap: active ? () => onChanged!(!value) : null,
        trailing: IgnorePointer(
          child: Switch(value: value, onChanged: active ? onChanged : null),
        ),
      ),
    );
  }
}
