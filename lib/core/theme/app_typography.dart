import 'package:flutter/material.dart';

/// Color-agnostic type scale. Colors are applied by the [ThemeData.textTheme]
/// (via `.apply`) or per-widget. Numeric styles enable tabular figures so
/// weights, reps and timers do not jitter as digits change.
abstract final class AppTypography {
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  static const TextStyle display = TextStyle(
    fontSize: 34,
    height: 1.08,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
  );
  static const TextStyle headingXl = TextStyle(
    fontSize: 28,
    height: 1.14,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
  );
  static const TextStyle headingLg = TextStyle(
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );
  static const TextStyle headingMd = TextStyle(
    fontSize: 18,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
  );
  static const TextStyle titleMd = TextStyle(
    fontSize: 16,
    height: 1.3,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
  );
  static const TextStyle bodyLg = TextStyle(
    fontSize: 16,
    height: 1.45,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle bodyMd = TextStyle(
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle bodySm = TextStyle(
    fontSize: 13,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle label = TextStyle(
    fontSize: 13,
    height: 1.2,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    height: 1.3,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle overline = TextStyle(
    fontSize: 11,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.8,
  );

  // Numeric / stat styles (tabular figures).
  static const TextStyle numericXl = TextStyle(
    fontSize: 40,
    height: 1.0,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
    fontFeatures: _tabular,
  );
  static const TextStyle numericLg = TextStyle(
    fontSize: 26,
    height: 1.0,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    fontFeatures: _tabular,
  );
  static const TextStyle numericMd = TextStyle(
    fontSize: 17,
    height: 1.1,
    fontWeight: FontWeight.w700,
    fontFeatures: _tabular,
  );

  /// Builds a Material [TextTheme] from the scale for the given text color.
  static TextTheme textTheme(Color color) {
    TextStyle c(TextStyle s) => s.copyWith(color: color);
    return TextTheme(
      displayLarge: c(display),
      displayMedium: c(headingXl),
      headlineMedium: c(headingLg),
      headlineSmall: c(headingMd),
      titleLarge: c(headingMd),
      titleMedium: c(titleMd),
      bodyLarge: c(bodyLg),
      bodyMedium: c(bodyMd),
      bodySmall: c(bodySm),
      labelLarge: c(label),
      labelMedium: c(caption),
      labelSmall: c(overline),
    );
  }
}
