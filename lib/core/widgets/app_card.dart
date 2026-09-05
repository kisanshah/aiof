import 'package:flutter/material.dart';

import '../theme/theme.dart';

/// A surface container with the app's border/radius language. Adds ink feedback
/// automatically when [onTap] is provided.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.color,
    this.borderRadius = AppRadii.rLg,
    this.bordered = true,
    this.onLongPress,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final BorderRadius borderRadius;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final decoration = BoxDecoration(
      color: color ?? c.surface,
      borderRadius: borderRadius,
      border: bordered ? Border.all(color: c.border) : null,
    );

    if (onTap == null && onLongPress == null) {
      return Container(
        decoration: decoration,
        padding: padding,
        child: child,
      );
    }

    return Material(
      color: color ?? c.surface,
      borderRadius: borderRadius,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: borderRadius,
        splashColor: c.primary.withValues(alpha: 0.06),
        highlightColor: c.primary.withValues(alpha: 0.04),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            border: bordered ? Border.all(color: c.border) : null,
          ),
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
