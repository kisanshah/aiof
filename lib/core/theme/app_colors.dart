import 'package:flutter/material.dart';

/// Semantic color tokens carried by both the light and dark themes as a
/// [ThemeExtension]. Widgets read these via `context.colors` so light/dark
/// parity is guaranteed by construction — every token exists in both palettes.
///
/// The system is near-monochrome: a dark charcoal **ink** is the action color
/// (buttons, selected state, one dark stat tile), paired with soft **pastel**
/// accent fills (peach / blue / lilac / mint / pink) for stat tiles and feature
/// banners. Red is no longer the brand — it survives only as `danger`.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSunken,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.success,
    required this.warning,
    required this.danger,
    required this.info,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.water,
    required this.warmup,
    required this.working,
    required this.dropSet,
    required this.failure,
    required this.overlay,
    required this.shadow,
    required this.accentPeach,
    required this.accentBlue,
    required this.accentLilac,
    required this.accentMint,
    required this.accentPink,
    required this.heatmap0,
    required this.heatmap1,
    required this.heatmap2,
    required this.heatmap3,
  });

  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceSunken;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;

  /// The ink action color (buttons, selected state). Near-black in light, near
  /// white in dark.
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color success;
  final Color warning;
  final Color danger;

  /// Neutral-informational accent (post-workout window, tips).
  final Color info;

  // Macro accents — one per nutrient so rings, bars and legends agree.
  final Color protein;
  final Color carbs;
  final Color fat;

  /// Hydration accent.
  final Color water;

  // Set-type accents.
  final Color warmup;
  final Color working;
  final Color dropSet;
  final Color failure;

  final Color overlay;
  final Color shadow;

  // Pastel accent fills — the signature of the look. Text on these is
  // [textPrimary] (the ink), so they always carry a readable dark label.
  final Color accentPeach;
  final Color accentBlue;
  final Color accentLilac;
  final Color accentMint;
  final Color accentPink;

  // Muscle-activation heatmap bands (Phase 5): 0 / low / optimal / high.
  final Color heatmap0;
  final Color heatmap1;
  final Color heatmap2;
  final Color heatmap3;

  /// All five pastel fills, in a stable order — handy for cycling across a grid.
  List<Color> get pastels =>
      [accentPeach, accentBlue, accentLilac, accentMint, accentPink];

  static const AppColors lightColors = AppColors(
    background: Color(0xFFF4F6F5),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFEBEEED),
    border: Color(0xFFE6E9E8),
    borderStrong: Color(0xFFD5DAD8),
    textPrimary: Color(0xFF1B2524),
    textSecondary: Color(0xFF6A7471),
    textTertiary: Color(0xFF9BA4A1),
    primary: Color(0xFF222E2C),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE9EDEB),
    onPrimarySoft: Color(0xFF222E2C),
    success: Color(0xFF1F9D6B),
    warning: Color(0xFFC9820E),
    danger: Color(0xFFE1453A),
    info: Color(0xFF2F6FD0),
    protein: Color(0xFF2E9E2E),
    carbs: Color(0xFFD99206),
    fat: Color(0xFFE07204),
    water: Color(0xFF0082AD),
    warmup: Color(0xFFD98324),
    working: Color(0xFF2F6FD0),
    dropSet: Color(0xFF6C5CE7),
    failure: Color(0xFFE1453A),
    overlay: Color(0xFF10201D),
    shadow: Color(0xFF16211F),
    accentPeach: Color(0xFFF7E4C3),
    accentBlue: Color(0xFFD7E8EC),
    accentLilac: Color(0xFFE7DCF0),
    accentMint: Color(0xFFD9EBDE),
    accentPink: Color(0xFFF6DEE3),
    heatmap0: Color(0xFFEDEFEE),
    heatmap1: Color(0xFFCFE6DA),
    heatmap2: Color(0xFF7FC6A3),
    heatmap3: Color(0xFF2E8F63),
  );

  static const AppColors darkColors = AppColors(
    background: Color(0xFF0E1211),
    surface: Color(0xFF161B1A),
    surfaceElevated: Color(0xFF1C2221),
    surfaceSunken: Color(0xFF212827),
    border: Color(0xFF262D2C),
    borderStrong: Color(0xFF333B39),
    textPrimary: Color(0xFFF0F3F2),
    textSecondary: Color(0xFFA3ADAA),
    textTertiary: Color(0xFF6C7673),
    primary: Color(0xFFEDEFEE),
    onPrimary: Color(0xFF16201E),
    primarySoft: Color(0xFF242B2A),
    onPrimarySoft: Color(0xFFEDEFEE),
    success: Color(0xFF2BB57E),
    warning: Color(0xFFE0A94A),
    danger: Color(0xFFFF6155),
    info: Color(0xFF5B9BF0),
    protein: Color(0xFF55C95A),
    carbs: Color(0xFFF0B544),
    fat: Color(0xFFFF9A3D),
    water: Color(0xFF3FC0E8),
    warmup: Color(0xFFE8A33D),
    working: Color(0xFF5B9BF0),
    dropSet: Color(0xFF8B7BFF),
    failure: Color(0xFFFF6155),
    overlay: Color(0xFF000000),
    shadow: Color(0xFF000000),
    accentPeach: Color(0xFF342E22),
    accentBlue: Color(0xFF1E2D32),
    accentLilac: Color(0xFF2A2536),
    accentMint: Color(0xFF1F302A),
    accentPink: Color(0xFF342430),
    heatmap0: Color(0xFF242B2A),
    heatmap1: Color(0xFF2C4A3D),
    heatmap2: Color(0xFF4E9C75),
    heatmap3: Color(0xFF78D3A6),
  );

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceSunken,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? primary,
    Color? onPrimary,
    Color? primarySoft,
    Color? onPrimarySoft,
    Color? success,
    Color? warning,
    Color? danger,
    Color? info,
    Color? protein,
    Color? carbs,
    Color? fat,
    Color? water,
    Color? warmup,
    Color? working,
    Color? dropSet,
    Color? failure,
    Color? overlay,
    Color? shadow,
    Color? accentPeach,
    Color? accentBlue,
    Color? accentLilac,
    Color? accentMint,
    Color? accentPink,
    Color? heatmap0,
    Color? heatmap1,
    Color? heatmap2,
    Color? heatmap3,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primarySoft: primarySoft ?? this.primarySoft,
      onPrimarySoft: onPrimarySoft ?? this.onPrimarySoft,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      danger: danger ?? this.danger,
      info: info ?? this.info,
      protein: protein ?? this.protein,
      carbs: carbs ?? this.carbs,
      fat: fat ?? this.fat,
      water: water ?? this.water,
      warmup: warmup ?? this.warmup,
      working: working ?? this.working,
      dropSet: dropSet ?? this.dropSet,
      failure: failure ?? this.failure,
      overlay: overlay ?? this.overlay,
      shadow: shadow ?? this.shadow,
      accentPeach: accentPeach ?? this.accentPeach,
      accentBlue: accentBlue ?? this.accentBlue,
      accentLilac: accentLilac ?? this.accentLilac,
      accentMint: accentMint ?? this.accentMint,
      accentPink: accentPink ?? this.accentPink,
      heatmap0: heatmap0 ?? this.heatmap0,
      heatmap1: heatmap1 ?? this.heatmap1,
      heatmap2: heatmap2 ?? this.heatmap2,
      heatmap3: heatmap3 ?? this.heatmap3,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceElevated: l(surfaceElevated, other.surfaceElevated),
      surfaceSunken: l(surfaceSunken, other.surfaceSunken),
      border: l(border, other.border),
      borderStrong: l(borderStrong, other.borderStrong),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      primary: l(primary, other.primary),
      onPrimary: l(onPrimary, other.onPrimary),
      primarySoft: l(primarySoft, other.primarySoft),
      onPrimarySoft: l(onPrimarySoft, other.onPrimarySoft),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      danger: l(danger, other.danger),
      info: l(info, other.info),
      protein: l(protein, other.protein),
      carbs: l(carbs, other.carbs),
      fat: l(fat, other.fat),
      water: l(water, other.water),
      warmup: l(warmup, other.warmup),
      working: l(working, other.working),
      dropSet: l(dropSet, other.dropSet),
      failure: l(failure, other.failure),
      overlay: l(overlay, other.overlay),
      shadow: l(shadow, other.shadow),
      accentPeach: l(accentPeach, other.accentPeach),
      accentBlue: l(accentBlue, other.accentBlue),
      accentLilac: l(accentLilac, other.accentLilac),
      accentMint: l(accentMint, other.accentMint),
      accentPink: l(accentPink, other.accentPink),
      heatmap0: l(heatmap0, other.heatmap0),
      heatmap1: l(heatmap1, other.heatmap1),
      heatmap2: l(heatmap2, other.heatmap2),
      heatmap3: l(heatmap3, other.heatmap3),
    );
  }
}
