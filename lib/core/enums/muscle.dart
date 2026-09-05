import 'muscle_category.dart';

/// Which side of the anatomical diagram a muscle renders on (Phase 5 heatmap).
enum BodyRegion { front, back, both }

/// Specific muscle used for precise heatmap load distribution (100% primary /
/// 50% secondary). Each muscle maps up to a [MuscleCategory] for filtering.
enum Muscle {
  chest,
  lats,
  upperBack,
  traps,
  lowerBack,
  frontDelts,
  sideDelts,
  rearDelts,
  biceps,
  triceps,
  forearms,
  abs,
  obliques,
  quads,
  hamstrings,
  glutes,
  calves,
  fullBody;

  String get label => switch (this) {
        Muscle.chest => 'Chest',
        Muscle.lats => 'Lats',
        Muscle.upperBack => 'Upper Back',
        Muscle.traps => 'Trapezius',
        Muscle.lowerBack => 'Lower Back',
        Muscle.frontDelts => 'Front Delts',
        Muscle.sideDelts => 'Side Delts',
        Muscle.rearDelts => 'Rear Delts',
        Muscle.biceps => 'Biceps',
        Muscle.triceps => 'Triceps',
        Muscle.forearms => 'Forearms',
        Muscle.abs => 'Abdominals',
        Muscle.obliques => 'Obliques',
        Muscle.quads => 'Quadriceps',
        Muscle.hamstrings => 'Hamstrings',
        Muscle.glutes => 'Glutes',
        Muscle.calves => 'Calves',
        Muscle.fullBody => 'Full Body',
      };

  MuscleCategory get category => switch (this) {
        Muscle.chest => MuscleCategory.chest,
        Muscle.lats => MuscleCategory.back,
        Muscle.upperBack => MuscleCategory.back,
        Muscle.traps => MuscleCategory.back,
        Muscle.lowerBack => MuscleCategory.back,
        Muscle.frontDelts => MuscleCategory.shoulders,
        Muscle.sideDelts => MuscleCategory.shoulders,
        Muscle.rearDelts => MuscleCategory.shoulders,
        Muscle.biceps => MuscleCategory.arms,
        Muscle.triceps => MuscleCategory.arms,
        Muscle.forearms => MuscleCategory.arms,
        Muscle.abs => MuscleCategory.core,
        Muscle.obliques => MuscleCategory.core,
        Muscle.quads => MuscleCategory.legs,
        Muscle.hamstrings => MuscleCategory.legs,
        Muscle.glutes => MuscleCategory.legs,
        Muscle.calves => MuscleCategory.legs,
        Muscle.fullBody => MuscleCategory.cardio,
      };

  BodyRegion get region => switch (this) {
        Muscle.chest => BodyRegion.front,
        Muscle.lats => BodyRegion.back,
        Muscle.upperBack => BodyRegion.back,
        Muscle.traps => BodyRegion.both,
        Muscle.lowerBack => BodyRegion.back,
        Muscle.frontDelts => BodyRegion.front,
        Muscle.sideDelts => BodyRegion.both,
        Muscle.rearDelts => BodyRegion.back,
        Muscle.biceps => BodyRegion.front,
        Muscle.triceps => BodyRegion.back,
        Muscle.forearms => BodyRegion.both,
        Muscle.abs => BodyRegion.front,
        Muscle.obliques => BodyRegion.front,
        Muscle.quads => BodyRegion.front,
        Muscle.hamstrings => BodyRegion.back,
        Muscle.glutes => BodyRegion.back,
        Muscle.calves => BodyRegion.both,
        Muscle.fullBody => BodyRegion.both,
      };
}
