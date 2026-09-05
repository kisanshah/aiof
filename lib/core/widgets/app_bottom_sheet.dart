import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../theme/theme.dart';

/// Presents a themed modal bottom sheet (rounded top, drag handle via
/// [SheetHeader], safe-area aware).
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    backgroundColor: context.colors.surface,
    barrierColor: context.colors.overlay.withValues(alpha: 0.5),
    builder: builder,
  );
}

/// The small grab handle rendered at the top of a sheet.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: context.colors.borderStrong,
          borderRadius: AppRadii.rPill,
        ),
      ),
    );
  }
}

/// A sheet header row: title (+ optional subtitle) and a close button.
class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onClose,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.headingLg.copyWith(color: c.textPrimary)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!,
                      style: AppTypography.bodySm.copyWith(color: c.textSecondary)),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
          if (onClose != null)
            IconButton(
              onPressed: onClose ?? () => Navigator.of(context).pop(),
              icon: Icon(HugeIcons.strokeRoundedCancel01, size: 22, color: c.textSecondary),
              style: IconButton.styleFrom(
                backgroundColor: c.surfaceSunken,
                minimumSize: const Size(38, 38),
              ),
            ),
        ],
      ),
    );
  }
}
