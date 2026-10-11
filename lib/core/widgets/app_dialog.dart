import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'app_button.dart';

/// Severity of a confirmation, which decides the accent on the confirm action.
enum AppDialogTone { neutral, danger }

/// Presents a dialog using the app's [DialogThemeData]. Routed through here
/// rather than `showDialog` directly so every dialog picks up the themed
/// barrier colour and inset padding.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: builder,
  );
}

/// A yes/no confirmation. Resolves to `true` only when the user confirms —
/// dismissing by barrier or back gesture resolves to `false`, never `null`.
Future<bool> showAppConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  AppDialogTone tone = AppDialogTone.neutral,
}) async {
  final result = await showAppDialog<bool>(
    context,
    builder: (dialogContext) => AppDialog(
      title: title,
      message: message,
      actions: [
        AppButton(
          label: cancelLabel,
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.medium,
          expand: false,
          onPressed: () => Navigator.of(dialogContext).pop(false),
        ),
        AppButton(
          label: confirmLabel,
          variant: tone == AppDialogTone.danger
              ? AppButtonVariant.danger
              : AppButtonVariant.primary,
          size: AppButtonSize.medium,
          expand: false,
          onPressed: () => Navigator.of(dialogContext).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// The app's dialog shell: optional tinted icon, title, message and a trailing
/// action row that wraps to a column when the labels are too wide.
class AppDialog extends StatelessWidget {
  const AppDialog({
    super.key,
    required this.title,
    this.message,
    this.icon,
    this.iconColor,
    this.content,
    this.actions = const [],
  });

  final String title;
  final String? message;
  final IconData? icon;
  final Color? iconColor;

  /// Custom body rendered between the message and the actions.
  final Widget? content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final accent = iconColor ?? c.primary;

    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Center(
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 26, color: accent),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            Text(
              title,
              textAlign: icon != null ? TextAlign.center : TextAlign.start,
              style: AppTypography.headingMd.copyWith(color: c.textPrimary),
            ),
            if (message != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                message!,
                textAlign: icon != null ? TextAlign.center : TextAlign.start,
                style: AppTypography.bodyMd.copyWith(color: c.textSecondary),
              ),
            ],
            if (content != null) ...[
              const SizedBox(height: AppSpacing.lg),
              content!,
            ],
            if (actions.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: AppSpacing.md),
                    Expanded(child: actions[i]),
                  ],
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
