/// Pure analytics formulas (kept side-effect free so they're trivially tested).
abstract final class AnalyticsMath {
  /// Brzycki estimated 1-rep max: `weight / (1.0278 - 0.0278 × reps)`.
  /// Guards the formula's valid low-rep range and degrades gracefully.
  static double brzycki1RM(double weight, int reps) {
    if (weight <= 0 || reps <= 0) return 0;
    if (reps == 1) return weight;
    final r = reps.clamp(1, 20);
    final denom = 1.0278 - 0.0278 * r;
    if (denom <= 0.1) return weight * (1 + r / 30); // Epley-style fallback
    return weight / denom;
  }
}
