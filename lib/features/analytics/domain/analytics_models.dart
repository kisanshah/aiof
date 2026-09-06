import '../../../core/enums/enums.dart';

/// Selectable analytics timeframe.
enum AnalyticsRange {
  week,
  month,
  quarter,
  all;

  String get label => switch (this) {
        AnalyticsRange.week => 'Week',
        AnalyticsRange.month => 'Month',
        AnalyticsRange.quarter => '3 Months',
        AnalyticsRange.all => 'All time',
      };

  Duration? get window => switch (this) {
        AnalyticsRange.week => const Duration(days: 7),
        AnalyticsRange.month => const Duration(days: 30),
        AnalyticsRange.quarter => const Duration(days: 90),
        AnalyticsRange.all => null,
      };
}

/// An exercise that contributed set-load to a muscle, with its share.
class MuscleContribution {
  const MuscleContribution({required this.exerciseName, required this.sets});
  final String exerciseName;
  final double sets;
}

/// Best estimated 1RM for an exercise in the timeframe.
class ExerciseOneRm {
  const ExerciseOneRm({
    required this.exerciseName,
    required this.oneRm,
    required this.weight,
    required this.reps,
  });
  final String exerciseName;
  final double oneRm;
  final double weight;
  final int reps;
}

/// Aggregated analytics for a timeframe.
class AnalyticsData {
  const AnalyticsData({
    required this.muscleLoad,
    required this.muscleContributions,
    required this.volumeByCategory,
    required this.oneRms,
    required this.totalVolume,
    required this.totalSets,
    required this.workoutDays,
  });

  /// Weighted set-load per muscle (100% primary / 50% secondary).
  final Map<Muscle, double> muscleLoad;

  /// Contributing exercises per muscle (for the tap-through sheet).
  final Map<Muscle, List<MuscleContribution>> muscleContributions;

  final Map<MuscleCategory, double> volumeByCategory;
  final List<ExerciseOneRm> oneRms;
  final double totalVolume;
  final int totalSets;
  final int workoutDays;

  bool get isEmpty => totalSets == 0;

  static const empty = AnalyticsData(
    muscleLoad: {},
    muscleContributions: {},
    volumeByCategory: {},
    oneRms: [],
    totalVolume: 0,
    totalSets: 0,
    workoutDays: 0,
  );
}
