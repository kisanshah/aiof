import 'package:material_ui/material_ui.dart';

/// Typographic scale carried by the theme as a [ThemeExtension] so every text
/// style resolves from one place and inherits the active palette's text color.
///
/// Read it via `context.text` — e.g. `context.text.semibold16`, or
/// `context.text.custom(size: 15, weight: 560)` for a one-off. Weight is driven
/// by the **variable** font's `wght` axis via [FontVariation], so any value in
/// 200–800 can be dialled in — not just the named steps.
///
/// Numeric/stat styles ([numericMd], [numericLg], [numericXl]) enable tabular
/// figures so weights, reps and timers don't jitter as digits change.
@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles({required this.color});

  /// Default text color, set from the palette's `textPrimary` by the theme.
  final Color color;

  /// The bundled variable font (see pubspec `fonts:`).
  static const String fontFamily = 'PlusJakartaSans';

  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  /// Maps a continuous weight to the nearest [FontWeight] (semantic fallback —
  /// the `wght` [FontVariation] is what actually drives the rendered weight).
  static FontWeight _nearest(double w) {
    if (w < 350) return FontWeight.w300;
    if (w < 450) return FontWeight.w400;
    if (w < 550) return FontWeight.w500;
    if (w < 650) return FontWeight.w600;
    if (w < 750) return FontWeight.w700;
    return FontWeight.w800;
  }

  TextStyle _style(
    double size,
    double weight, {
    Color? color,
    double? height,
    double? letterSpacing,
    bool tabular = false,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      fontWeight: _nearest(weight),
      fontVariations: [FontVariation('wght', weight)],
      height: height,
      letterSpacing: letterSpacing,
      color: color ?? this.color,
      fontFeatures: tabular ? _tabular : null,
    );
  }

  /// One-off style generator with a precise weight:
  /// `context.text.custom(size: 15, weight: 560)`.
  TextStyle custom({
    required double size,
    double weight = 400,
    Color? color,
    double? height,
    double? letterSpacing,
    bool tabular = false,
  }) =>
      _style(
        size,
        weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        tabular: tabular,
      );

  // ==================== Regular (400) ====================
  TextStyle get regular8 => _style(8, 400);
  TextStyle get regular10 => _style(10, 400);
  TextStyle get regular11 => _style(11, 400);
  TextStyle get regular12 => _style(12, 400);
  TextStyle get regular13 => _style(13, 400, height: 1.4);
  TextStyle get regular14 => _style(14, 400, height: 1.45);
  TextStyle get regular15 => _style(15, 400, height: 1.45);
  TextStyle get regular16 => _style(16, 400, height: 1.45);
  TextStyle get regular17 => _style(17, 400);
  TextStyle get regular18 => _style(18, 400);
  TextStyle get regular20 => _style(20, 400);
  TextStyle get regular22 => _style(22, 400);
  TextStyle get regular24 => _style(24, 400);

  // ==================== Medium (500) ====================
  TextStyle get medium10 => _style(10, 500);
  TextStyle get medium11 => _style(11, 500);
  TextStyle get medium12 => _style(12, 500, height: 1.3);
  TextStyle get medium13 => _style(13, 500);
  TextStyle get medium14 => _style(14, 500);
  TextStyle get medium15 => _style(15, 500);
  TextStyle get medium16 => _style(16, 500);
  TextStyle get medium17 => _style(17, 500);
  TextStyle get medium18 => _style(18, 500);
  TextStyle get medium20 => _style(20, 500);
  TextStyle get medium22 => _style(22, 500);

  // ==================== Semibold (600) ====================
  TextStyle get semibold10 => _style(10, 600);
  TextStyle get semibold11 => _style(11, 600);
  TextStyle get semibold12 => _style(12, 600);
  TextStyle get semibold13 => _style(13, 600, letterSpacing: 0.1);
  TextStyle get semibold14 => _style(14, 600);
  TextStyle get semibold15 => _style(15, 600);
  TextStyle get semibold16 => _style(16, 600, letterSpacing: -0.1);
  TextStyle get semibold17 => _style(17, 600);
  TextStyle get semibold18 => _style(18, 600);
  TextStyle get semibold20 => _style(20, 600);
  TextStyle get semibold22 => _style(22, 600);

  // ==================== Bold (700) ====================
  TextStyle get bold11 => _style(11, 700);
  TextStyle get bold12 => _style(12, 700);
  TextStyle get bold13 => _style(13, 700);
  TextStyle get bold14 => _style(14, 700);
  TextStyle get bold15 => _style(15, 700);
  TextStyle get bold16 => _style(16, 700, letterSpacing: -0.1);
  TextStyle get bold18 => _style(18, 700, height: 1.25, letterSpacing: -0.2);
  TextStyle get bold20 => _style(20, 700, height: 1.2, letterSpacing: -0.3);
  TextStyle get bold22 => _style(22, 720, height: 1.18, letterSpacing: -0.4);
  TextStyle get bold24 => _style(24, 720, height: 1.15, letterSpacing: -0.5);
  TextStyle get bold28 => _style(28, 760, height: 1.12, letterSpacing: -0.6);
  TextStyle get bold34 => _style(34, 780, height: 1.06, letterSpacing: -0.8);

  // ==================== Tracked label ====================
  /// Small all-caps section label (tracked). Apply to uppercased text.
  TextStyle get overline =>
      _style(11, 700, height: 1.2, letterSpacing: 0.6);

  // ==================== Numeric / stat (tabular figures) ====================
  TextStyle get numericMd => _style(17, 700, height: 1.1, tabular: true);
  TextStyle get numericLg =>
      _style(26, 760, height: 1.0, letterSpacing: -0.6, tabular: true);
  TextStyle get numericXl =>
      _style(40, 780, height: 0.98, letterSpacing: -1.2, tabular: true);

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
