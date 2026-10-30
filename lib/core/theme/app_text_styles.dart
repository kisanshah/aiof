import 'package:flutter/material.dart';

/// Typographic scale carried by the theme as a [ThemeExtension] so every text
/// style resolves from one place and inherits the active palette's text color.
///
/// Read it via `context.text` — e.g. `context.text.semibold16`, or
/// `context.text.custom(size: 15, weight: 600)` for a one-off. The baked-in
/// [color] defaults to the palette's primary text color; pass a `color` to any
/// getter's `.copyWith` (or to [custom]) to override per widget.
///
/// Numeric/stat styles ([numericMd], [numericLg], [numericXl]) enable tabular
/// figures so weights, reps and timers don't jitter as digits change.
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles({required this.color});

  /// Default text color, set from the palette's `textPrimary` by the theme.
  final Color color;

  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  TextStyle _style(
    double size,
    FontWeight weight, {
    Color? color,
    double? height,
    double? letterSpacing,
    bool tabular = false,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? this.color,
      fontFeatures: tabular ? _tabular : null,
    );
  }

  /// Maps a numeric weight (400/500/600/700…) to the nearest [FontWeight].
  static FontWeight _weight(num weight) {
    final w = weight.round();
    if (w <= 350) return FontWeight.w300;
    if (w < 450) return FontWeight.w400;
    if (w < 550) return FontWeight.w500;
    if (w < 650) return FontWeight.w600;
    if (w < 750) return FontWeight.w700;
    return FontWeight.w800;
  }

  /// One-off style generator: `context.text.custom(size: 15, weight: 600)`.
  TextStyle custom({
    required double size,
    num weight = 400,
    Color? color,
    double? height,
    double? letterSpacing,
    bool tabular = false,
  }) =>
      _style(
        size,
        _weight(weight),
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        tabular: tabular,
      );

  // ==================== Regular (w400) ====================
  TextStyle get regular8 => _style(8, FontWeight.w400);
  TextStyle get regular10 => _style(10, FontWeight.w400);
  TextStyle get regular11 => _style(11, FontWeight.w400);
  TextStyle get regular12 => _style(12, FontWeight.w400);
  TextStyle get regular13 => _style(13, FontWeight.w400);
  TextStyle get regular14 => _style(14, FontWeight.w400);
  TextStyle get regular15 => _style(15, FontWeight.w400);
  TextStyle get regular16 => _style(16, FontWeight.w400);
  TextStyle get regular17 => _style(17, FontWeight.w400);
  TextStyle get regular18 => _style(18, FontWeight.w400);
  TextStyle get regular20 => _style(20, FontWeight.w400);
  TextStyle get regular22 => _style(22, FontWeight.w400);
  TextStyle get regular24 => _style(24, FontWeight.w400);

  // ==================== Medium (w500) ====================
  TextStyle get medium10 => _style(10, FontWeight.w500);
  TextStyle get medium11 => _style(11, FontWeight.w500);
  TextStyle get medium12 => _style(12, FontWeight.w500);
  TextStyle get medium13 => _style(13, FontWeight.w500);
  TextStyle get medium14 => _style(14, FontWeight.w500);
  TextStyle get medium15 => _style(15, FontWeight.w500);
  TextStyle get medium16 => _style(16, FontWeight.w500);
  TextStyle get medium17 => _style(17, FontWeight.w500);
  TextStyle get medium18 => _style(18, FontWeight.w500);
  TextStyle get medium20 => _style(20, FontWeight.w500);
  TextStyle get medium22 => _style(22, FontWeight.w500);

  // ==================== Semibold (w600) ====================
  TextStyle get semibold10 => _style(10, FontWeight.w600);
  TextStyle get semibold11 => _style(11, FontWeight.w600);
  TextStyle get semibold12 => _style(12, FontWeight.w600);
  TextStyle get semibold13 => _style(13, FontWeight.w600, letterSpacing: 0.1);
  TextStyle get semibold14 => _style(14, FontWeight.w600);
  TextStyle get semibold15 => _style(15, FontWeight.w600);
  TextStyle get semibold16 => _style(16, FontWeight.w600, letterSpacing: -0.1);
  TextStyle get semibold17 => _style(17, FontWeight.w600);
  TextStyle get semibold18 => _style(18, FontWeight.w600);
  TextStyle get semibold20 => _style(20, FontWeight.w600);
  TextStyle get semibold22 => _style(22, FontWeight.w600);

  // ==================== Bold (w700) ====================
  TextStyle get bold11 => _style(11, FontWeight.w700);
  TextStyle get bold12 => _style(12, FontWeight.w700);
  TextStyle get bold13 => _style(13, FontWeight.w700);
  TextStyle get bold14 => _style(14, FontWeight.w700);
  TextStyle get bold15 => _style(15, FontWeight.w700);
  TextStyle get bold16 => _style(16, FontWeight.w700, letterSpacing: -0.1);
  TextStyle get bold18 => _style(18, FontWeight.w700, letterSpacing: -0.2);
  TextStyle get bold20 => _style(20, FontWeight.w700, letterSpacing: -0.2);
  TextStyle get bold22 => _style(22, FontWeight.w700, letterSpacing: -0.3);
  TextStyle get bold24 => _style(24, FontWeight.w700, letterSpacing: -0.3);
  TextStyle get bold28 =>
      _style(28, FontWeight.w800, height: 1.14, letterSpacing: -0.4);
  TextStyle get bold34 =>
      _style(34, FontWeight.w800, height: 1.08, letterSpacing: -0.6);

  // ==================== Tracked label ====================
  /// Small all-caps section label (tracked). Apply to uppercased text.
  TextStyle get overline =>
      _style(11, FontWeight.w700, height: 1.2, letterSpacing: 0.8);

  // ==================== Numeric / stat (tabular figures) ====================
  TextStyle get numericMd => _style(17, FontWeight.w700, height: 1.1, tabular: true);
  TextStyle get numericLg =>
      _style(26, FontWeight.w800, height: 1.0, letterSpacing: -0.4, tabular: true);
  TextStyle get numericXl =>
      _style(40, FontWeight.w800, height: 1.0, letterSpacing: -1.0, tabular: true);

  /// Builds a Material [TextTheme] from this scale so stock widgets inherit it.
  TextTheme toTextTheme() {
    return TextTheme(
      displayLarge: bold34,
      displayMedium: bold28,
      headlineMedium: bold22,
      headlineSmall: bold18,
      titleLarge: bold18,
      titleMedium: semibold16,
      bodyLarge: regular16,
      bodyMedium: regular14,
      bodySmall: regular13,
      labelLarge: semibold13,
      labelMedium: medium12,
      labelSmall: overline,
    );
  }

  @override
  AppTextStyles copyWith({Color? color}) =>
      AppTextStyles(color: color ?? this.color);

  @override
  AppTextStyles lerp(ThemeExtension<AppTextStyles>? other, double t) {
    if (other is! AppTextStyles) return this;
    return AppTextStyles(color: Color.lerp(color, other.color, t) ?? color);
  }
}
