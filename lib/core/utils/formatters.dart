/// Shared value formatters.
abstract final class Formatters {
  /// Renders a weight without a trailing `.0` (e.g. 20.0 → "20", 22.5 → "22.5").
  static String weight(double? value) {
    if (value == null) return '';
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value.toString();
  }

  /// HH:MM:SS (or MM:SS under an hour) for stopwatch/duration display.
  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    String two(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '${two(h)}:${two(m)}:${two(s)}' : '${two(m)}:${two(s)}';
  }
}
