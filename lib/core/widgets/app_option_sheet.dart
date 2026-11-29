import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../theme/theme.dart';
import 'app_bottom_sheet.dart';

/// One row in an [showAppOptionSheet] list.
class AppOption<T> {
  const AppOption({
    required this.value,
    required this.label,
    this.description,
    this.icon,
  });

  final T value;
  final String label;
  final String? description;
  final IconData? icon;
}

/// A single-select sheet — the app's replacement for a dropdown. Returns the
/// chosen value, or `null` if the sheet was dismissed.
Future<T?> showAppOptionSheet<T>(
  BuildContext context, {
  required String title,
  String? subtitle,
  required List<AppOption<T>> options,
  required T selected,
}) {
  return showAppBottomSheet<T>(
    context,
    builder: (sheetContext) => AppSheet(
      title: title,
      subtitle: subtitle,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        0,
        AppSpacing.xl,
        AppSpacing.sm,
      ),
      child: Column(
        children: [
          for (final option in options)
            _OptionRow<T>(
              option: option,
              selected: option.value == selected,
              onTap: () => Navigator.of(sheetContext).pop(option.value),
            ),
        ],
      ),
    ),
  );
}

class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final AppOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: selected ? c.primarySoft : c.surfaceSunken,
        borderRadius: AppRadii.rMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadii.rMd,
          child: AnimatedContainer(
            duration: AppMotion.fast,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              borderRadius: AppRadii.rMd,
              border: Border.all(color: selected ? c.primary : c.border),
            ),
            child: Row(
              children: [
                if (option.icon != null) ...[
                  Icon(
                    option.icon,
                    size: 20,
                    color: selected ? c.onPrimarySoft : c.textSecondary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.label,
                        style: context.text.semibold16.copyWith(
                          color: selected ? c.onPrimarySoft : c.textPrimary,
                        ),
                      ),
                      if (option.description != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          option.description!,
                          style: context.text.regular13
                              .copyWith(color: c.textSecondary),
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected)
                  Icon(
                    HugeIcons.strokeRoundedTick02,
                    size: 20,
                    color: c.primary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
