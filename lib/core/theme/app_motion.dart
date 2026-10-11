import 'package:flutter/animation.dart';

/// Motion tokens. Durations are deliberately short — this app is used mid-set,
/// one-handed, so transitions must never sit between a tap and its feedback.
abstract final class AppMotion {
  /// Colour/opacity swaps on press: chips, toggles, set rows.
  static const Duration fast = Duration(milliseconds: 140);

  /// Default for size and layout changes.
  static const Duration medium = Duration(milliseconds: 240);

  /// Sheet and page-level choreography.
  static const Duration slow = Duration(milliseconds: 380);

  /// Standard easing for anything entering or resizing.
  static const Curve standard = Curves.easeOutCubic;

  /// Easing for things leaving the screen.
  static const Curve exit = Curves.easeInCubic;

  /// A touch of overshoot for confirmations (set completed, PR hit).
  static const Curve emphasis = Curves.easeOutBack;
}
