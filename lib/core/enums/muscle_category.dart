import 'package:flutter/widgets.dart';
import 'package:hugeicons/hugeicons.dart';

/// High-level muscle grouping used for catalog filtering (PRD filter chips).
enum MuscleCategory {
  chest,
  back,
  shoulders,
  arms,
  legs,
  core,
  cardio;

  String get label => switch (this) {
        MuscleCategory.chest => 'Chest',
        MuscleCategory.back => 'Back',
        MuscleCategory.shoulders => 'Shoulders',
        MuscleCategory.arms => 'Arms',
        MuscleCategory.legs => 'Legs',
        MuscleCategory.core => 'Core',
        MuscleCategory.cardio => 'Cardio',
      };

  IconData get icon => switch (this) {
        MuscleCategory.chest => HugeIcons.strokeRoundedBodyPartMuscle,
        MuscleCategory.back => HugeIcons.strokeRoundedBackMuscleBody,
        MuscleCategory.shoulders => HugeIcons.strokeRoundedBodyPartMuscle,
        MuscleCategory.arms => HugeIcons.strokeRoundedBodyWeight,
        MuscleCategory.legs => HugeIcons.strokeRoundedBodyPartLeg,
        MuscleCategory.core => HugeIcons.strokeRoundedBodyPartSixPack,
        MuscleCategory.cardio => HugeIcons.strokeRoundedWorkoutRun,
      };
}
