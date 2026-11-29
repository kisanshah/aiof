import 'package:material_ui/material_ui.dart';

import '../enums/enums.dart';
import 'app_colors.dart';
import 'app_text_styles.dart';

/// Ergonomic theme access: `context.colors.primary`, `context.text.semibold16`.
extension AppThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  AppTextStyles get text => Theme.of(this).extension<AppTextStyles>()!;
  TextTheme get textTheme => Theme.of(this).textTheme;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}

/// Maps a [SetType] to its accent color in the active palette.
extension SetTypeColorX on SetType {
  Color color(AppColors c) => switch (this) {
        SetType.warmup => c.warmup,
        SetType.working => c.working,
        SetType.dropSet => c.dropSet,
        SetType.failure => c.failure,
      };
}

/// Maps a heatmap set-load bucket to its band color (Phase 5).
extension HeatmapColorX on AppColors {
  Color heatmapForSets(double sets) {
    if (sets <= 0) return heatmap0;
    if (sets < 4) return heatmap1;
    if (sets < 9) return heatmap2;
    return heatmap3;
  }
}
