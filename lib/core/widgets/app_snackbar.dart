import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../theme/theme.dart';

enum AppSnackTone { neutral, success, warning, danger }

/// Transient feedback. Everything goes through here so tone, duration and the
/// floating geometry stay consistent — screens never build a raw [SnackBar].
abstract final class AppSnack {
  static void show(
    BuildContext context,
    String message, {
    AppSnackTone tone = AppSnackTone.neutral,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    final c = context.colors;
    final (Color background, Color foreground, IconData? icon) =
        switch (tone) {
      AppSnackTone.neutral => (c.textPrimary, c.background, null),
      AppSnackTone.success => (
          c.success,
          Colors.white,
          HugeIcons.strokeRoundedTick02,
        ),
      AppSnackTone.warning => (
          c.warning,
          Colors.white,
          HugeIcons.strokeRoundedAlert02,
        ),
      AppSnackTone.danger => (
          c.danger,
          Colors.white,
          HugeIcons.strokeRoundedAlert02,
        ),
    };

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: background,
          duration: duration,
          content: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: foreground),
                const SizedBox(width: AppSpacing.md),
              ],
              Expanded(
                child: Text(
                  message,
                  style: context.text.regular14.copyWith(color: foreground),
                ),
              ),
            ],
          ),
          action: actionLabel == null
              ? null
              : SnackBarAction(
                  label: actionLabel,
                  textColor: foreground,
                  onPressed: onAction ?? () {},
                ),
        ),
      );
  }

  static void success(BuildContext context, String message) =>
      show(context, message, tone: AppSnackTone.success);

  static void error(BuildContext context, String message) =>
      show(context, message, tone: AppSnackTone.danger);

  /// An undoable destructive action — the caller restores state in [onUndo].
  static void undoable(
    BuildContext context,
    String message, {
    required VoidCallback onUndo,
  }) =>
      show(
        context,
        message,
        actionLabel: 'Undo',
        onAction: onUndo,
        duration: const Duration(seconds: 5),
      );
}
