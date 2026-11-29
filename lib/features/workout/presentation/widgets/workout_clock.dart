import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/formatters.dart';

/// Renders a live-updating HH:MM:SS clock bound to a [Duration] notifier, so
/// only the clock repaints each second (not the surrounding widget tree).
class WorkoutClock extends StatelessWidget {
  const WorkoutClock({
    super.key,
    required this.listenable,
    required this.style,
  });

  final ValueListenable<Duration> listenable;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Duration>(
      valueListenable: listenable,
      builder: (_, value, __) => Text(Formatters.duration(value), style: style),
    );
  }
}
