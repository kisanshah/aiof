import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';

/// GitHub-style 12-month calendar heatmap of active workout days.
class ConsistencyGrid extends StatelessWidget {
  const ConsistencyGrid({super.key, required this.activeDays});

  /// Day-resolution [DateTime]s (midnight) with at least one completed session.
  final Set<DateTime> activeDays;

  static const double _cellSize = 12;
  static const double _gap = 3;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 364));
    final startMonday = start.subtract(Duration(days: (start.weekday - 1) % 7));

    final weeks = <List<DateTime>>[];
    var cursor = startMonday;
    while (!cursor.isAfter(today)) {
      weeks.add(List.generate(7, (i) => cursor.add(Duration(days: i))));
      cursor = cursor.add(const Duration(days: 7));
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      physics: const BouncingScrollPhysics(),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final week in weeks)
            Padding(
              padding: const EdgeInsets.only(right: _gap),
              child: Column(
                children: [
                  for (final day in week)
                    Padding(
                      padding: const EdgeInsets.only(bottom: _gap),
                      child: _cell(day, today, c),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(DateTime day, DateTime today, AppColors c) {
    if (day.isAfter(today)) {
      return const SizedBox(width: _cellSize, height: _cellSize);
    }
    final active = activeDays.contains(DateTime(day.year, day.month, day.day));
    return Container(
      width: _cellSize,
      height: _cellSize,
      decoration: BoxDecoration(
        color: active ? c.primary : c.surfaceSunken,
        borderRadius: BorderRadius.circular(3),
      ),
    );
  }
}
