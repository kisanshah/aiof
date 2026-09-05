import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/widgets/widgets.dart';

/// Progress & analytics tab. Muscle heatmap, volume tracking, 1RM and the
/// consistency grid land in Phase 5 — placeholder for now.
@RoutePage()
class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: const EmptyState(
        icon: HugeIcons.strokeRoundedChartLineData01,
        title: 'Progress is coming',
        message:
            'Muscle heatmaps, volume tracking and your consistency grid will '
            'appear here once you start logging workouts.',
      ),
    );
  }
}
