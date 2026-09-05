import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

/// Equipment classification used for catalog filtering.
enum Equipment {
  barbell,
  dumbbell,
  cable,
  machine,
  bodyweight,
  kettlebell,
  band,
  other;

  String get label => switch (this) {
        Equipment.barbell => 'Barbell',
        Equipment.dumbbell => 'Dumbbell',
        Equipment.cable => 'Cable',
        Equipment.machine => 'Machine',
        Equipment.bodyweight => 'Bodyweight',
        Equipment.kettlebell => 'Kettlebell',
        Equipment.band => 'Band',
        Equipment.other => 'Other',
      };

  IconData get icon => switch (this) {
        Equipment.barbell => HugeIcons.strokeRoundedDumbbell01,
        Equipment.dumbbell => HugeIcons.strokeRoundedDumbbell02,
        Equipment.cable => HugeIcons.strokeRoundedWorkoutBattleRopes,
        Equipment.machine => HugeIcons.strokeRoundedWorkoutSport,
        Equipment.bodyweight => HugeIcons.strokeRoundedBodyWeight,
        Equipment.kettlebell => HugeIcons.strokeRoundedKettlebell,
        Equipment.band => HugeIcons.strokeRoundedWorkoutStretching,
        Equipment.other => HugeIcons.strokeRoundedMoreHorizontal,
      };
}
