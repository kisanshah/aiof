import 'package:flutter/material.dart';

import '../theme/theme.dart';

enum AppButtonVariant { primary, tonal, secondary, ghost, danger }

enum AppButtonSize { small, medium, large }

/// The canonical button across the app. Handles variants, sizes, a leading
/// icon, loading state and full-width layout with consistent ink feedback.
///
/// This is a bespoke button rather than a themed [FilledButton] because the
/// app needs a loading state and a fixed height scale; the Material button
/// themes still exist so stock buttons inside dialogs and pickers match.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.icon,
    this.trailingIcon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final IconData? trailingIcon;
  final bool loading;
  final bool expand;

  double get _height => switch (size) {
        AppButtonSize.small => 38,
        AppButtonSize.medium => 46,
        AppButtonSize.large => 54,
      };

  double get _fontSize => size == AppButtonSize.small ? 14 : 15.5;

  double get _iconSize => size == AppButtonSize.small ? 16 : 19;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !loading;

    final (Color bg, Color fg, Color? border) = switch (variant) {
      AppButtonVariant.primary => (c.primary, c.onPrimary, null),
      AppButtonVariant.tonal => (c.primarySoft, c.onPrimarySoft, null),
      AppButtonVariant.danger => (c.danger, Colors.white, null),
      AppButtonVariant.secondary => (c.surfaceSunken, c.textPrimary, c.border),
      AppButtonVariant.ghost => (Colors.transparent, c.primary, null),
    };

    return AnimatedOpacity(
      duration: AppMotion.fast,
      opacity: enabled ? 1 : 0.5,
      child: Material(
        color: bg,
        borderRadius: AppRadii.rMd,
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: AppRadii.rMd,
          splashColor: fg.withValues(alpha: 0.12),
          highlightColor: fg.withValues(alpha: 0.06),
          child: Container(
            height: _height,
            width: expand ? double.infinity : null,
            padding: EdgeInsets.symmetric(
              horizontal: expand ? AppSpacing.lg : AppSpacing.xl,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadii.rMd,
              border: border != null ? Border.all(color: border) : null,
            ),
            child: Row(
              mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (loading) ...[
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      valueColor: AlwaysStoppedAnimation(fg),
                    ),
                  ),
                ] else ...[
                  if (icon != null) ...[
                    Icon(icon, size: _iconSize, color: fg),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: fg,
                        fontSize: _fontSize,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                  if (trailingIcon != null) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Icon(trailingIcon, size: _iconSize, color: fg),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A square, tinted icon-only action — used in app bars, sheet headers and
/// card corners where a labelled button would crowd the layout.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.color,
    this.background,
    this.size = 40,
    this.iconSize = 20,
    this.filled = true,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;
  final Color? background;
  final double size;
  final double iconSize;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = color ?? c.textSecondary;
    final bg = filled ? (background ?? c.surfaceSunken) : Colors.transparent;

    final button = Material(
      color: bg,
      borderRadius: AppRadii.rSm,
      child: InkWell(
        onTap: onPressed,
        borderRadius: AppRadii.rSm,
        splashColor: fg.withValues(alpha: 0.12),
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: iconSize, color: fg),
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}
