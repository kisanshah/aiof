import 'package:flutter/material.dart';

import '../theme/theme.dart';

enum AppButtonVariant { primary, secondary, ghost, danger }

enum AppButtonSize { small, medium, large }

/// The canonical button across the app. Handles variants, sizes, a leading
/// icon, loading state and full-width layout with consistent ink feedback.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.size = AppButtonSize.large,
    this.icon,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final AppButtonSize size;
  final IconData? icon;
  final bool loading;
  final bool expand;

  double get _height => switch (size) {
        AppButtonSize.small => 38,
        AppButtonSize.medium => 46,
        AppButtonSize.large => 54,
      };

  double get _fontSize => size == AppButtonSize.small ? 14 : 15.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !loading;

    final (Color bg, Color fg, Color? border) = switch (variant) {
      AppButtonVariant.primary => (c.primary, c.onPrimary, null),
      AppButtonVariant.danger => (c.danger, Colors.white, null),
      AppButtonVariant.secondary => (c.surfaceSunken, c.textPrimary, c.border),
      AppButtonVariant.ghost => (Colors.transparent, c.primary, null),
    };

    return Opacity(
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
                    Icon(icon, size: 19, color: fg),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      color: fg,
                      fontSize: _fontSize,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
