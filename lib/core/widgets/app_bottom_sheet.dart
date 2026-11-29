import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../theme/theme.dart';

/// Presents a modal bottom sheet using the app's [BottomSheetThemeData]
/// (rounded top, themed barrier, max width).
///
/// Keyboard insets are deliberately NOT applied here — several sheets already
/// apply their own, and padding twice pushes the content clear off-screen.
/// [AppSheet] handles it for anything built on top of this.
Future<T?> showAppBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool isDismissible = true,
  bool enableDrag = true,
  bool useRootNavigator = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useRootNavigator: useRootNavigator,
    // Insets are handled inside the sheets themselves (AppSheet and the raw
    // sheets each wrap a bottom SafeArea / add the view inset) so the surface
    // fills to the screen edge while the action clears the home indicator.
    useSafeArea: false,
    builder: builder,
  );
}

/// The small grab handle rendered at the top of a sheet.
class SheetHandle extends StatelessWidget {
  const SheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final sheetTheme = Theme.of(context).bottomSheetTheme;
    final size = sheetTheme.dragHandleSize ?? const Size(40, 4);
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
        width: size.width,
        height: size.height,
        decoration: BoxDecoration(
          color: sheetTheme.dragHandleColor ?? context.colors.borderStrong,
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
                Text(title,
                    style: context.text.bold22.copyWith(color: c.textPrimary)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle!,
                      style: context.text.regular13
                          .copyWith(color: c.textSecondary)),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
          if (onClose != null)
            Padding(
              padding: const EdgeInsets.only(left: AppSpacing.sm),
              child: IconButton.filledTonal(
                icon: const Icon(HugeIcons.strokeRoundedCancel01),
                iconSize: 18,
                constraints: const BoxConstraints.tightFor(width: 38, height: 38),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: c.surfaceElevated,
                  foregroundColor: c.textPrimary,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadii.rMd,
                  ),
                ),
                onPressed: onClose,
              ),
            ),
        ],
      ),
    );
  }
}

/// Standard sheet layout: handle, header, a scrollable body that never grows
/// past [maxHeightFactor] of the screen, and a pinned footer for the primary
/// action. Lets a sheet's content stay scrollable without the action scrolling
/// out of reach.
class AppSheet extends StatelessWidget {
  const AppSheet({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.footer,
    this.headerTrailing,
    this.showHandle = true,
    this.showClose = true,
    this.maxHeightFactor = 0.9,
    this.padding = const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
  });

  final String title;
  final String? subtitle;
  final Widget child;

  /// Pinned below the scroll area — typically a primary [FilledButton].
  final Widget? footer;
  final Widget? headerTrailing;
  final bool showHandle;
  final bool showClose;
  final double maxHeightFactor;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final media = MediaQuery.of(context);
    final keyboard = media.viewInsets.bottom;
    // The home-indicator inset, so the pinned footer (or the trailing gap on a
    // footer-less sheet) clears it while the sheet surface fills to the edge.
    final bottomInset = media.viewPadding.bottom;
    // Shrink against the keyboard as well as lifting above it, so the pinned
    // footer stays reachable instead of being pushed past the top of the sheet.
    final maxHeight = (media.size.height - keyboard) * maxHeightFactor;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showHandle) const SheetHandle(),
            SheetHeader(
              title: title,
              subtitle: subtitle,
              trailing: headerTrailing,
              onClose: showClose ? () => Navigator.of(context).pop() : null,
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: padding,
                physics: const BouncingScrollPhysics(),
                child: child,
              ),
            ),
            if (footer != null)
              Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.lg + bottomInset,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: footer!,
              )
            else
              SizedBox(height: AppSpacing.xl + bottomInset),
          ],
        ),
      ),
    );
  }
}
