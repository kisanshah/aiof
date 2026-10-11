import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Shadow scale. Shadows are derived from the palette's `shadow` token rather
/// than Material's elevation overlays so light and dark stay in step — dark
/// surfaces lift with a deeper, tighter shadow instead of a lighter tint.
abstract final class AppElevation {
  /// Resting surfaces: cards, list rows.
  static List<BoxShadow> level1(AppColors c, {bool dark = false}) => [
        BoxShadow(
          color: c.shadow.withValues(alpha: dark ? 0.40 : 0.04),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];

  /// Raised surfaces: popovers, floating banners, the workout mini-player.
  static List<BoxShadow> level2(AppColors c, {bool dark = false}) => [
        BoxShadow(
          color: c.shadow.withValues(alpha: dark ? 0.50 : 0.08),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ];

  /// Modal surfaces: bottom sheets, dialogs.
  static List<BoxShadow> level3(AppColors c, {bool dark = false}) => [
        BoxShadow(
          color: c.shadow.withValues(alpha: dark ? 0.60 : 0.12),
          blurRadius: 32,
          offset: const Offset(0, 12),
        ),
      ];

  /// A colored glow used by primary call-to-action surfaces (the Start button).
  static List<BoxShadow> glow(Color color, {double opacity = 0.35}) => [
        BoxShadow(
          color: color.withValues(alpha: opacity),
          blurRadius: 14,
          offset: const Offset(0, 5),
        ),
      ];
}
