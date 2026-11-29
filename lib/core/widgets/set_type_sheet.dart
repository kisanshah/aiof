import 'package:material_ui/material_ui.dart';
import 'package:hugeicons/hugeicons.dart';

import '../enums/enums.dart';
import '../theme/theme.dart';
import 'app_bottom_sheet.dart';

/// Bottom sheet to pick a [SetType]. Returns the chosen type (or null).
/// Shared by the routine builder and the live workout logger.
Future<SetType?> showSetTypeSheet(BuildContext context, SetType current) {
  return showAppBottomSheet<SetType>(
    context,
    isScrollControlled: false,
    builder: (sheetContext) {
      final c = sheetContext.colors;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            SheetHeader(
              title: 'Set type',
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            for (final type in SetType.values)
              ListTile(
                onTap: () => Navigator.of(sheetContext).pop(type),
                leading: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: type.color(c).withValues(alpha: 0.16),
                    borderRadius: AppRadii.rSm,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    type.badge ?? '#',
                    style: context.text.semibold13.copyWith(
                      color: type.color(c),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                title: Text(
                  type.label,
                  style: context.text.semibold16.copyWith(color: c.textPrimary),
                ),
                trailing: type == current
                    ? Icon(HugeIcons.strokeRoundedTick02, color: c.primary, size: 20)
                    : null,
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      );
    },
  );
}
