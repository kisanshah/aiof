import 'package:injectable/injectable.dart';

import '../../../core/database/daos/analytics_dao.dart';
import '../../../core/enums/enums.dart';
import '../../../core/domain/analytics_math.dart';
import '../domain/analytics_models.dart';

/// Computes the analytics summaries from raw completed sets, applying the
/// PRD load-distribution rule (100% to the primary muscle, 50% to each
/// secondary muscle) and the Brzycki 1RM estimate.
@lazySingleton
class AnalyticsRepository {
  AnalyticsRepository(this._dao);

  final AnalyticsDao _dao;

  int? _sinceMs(AnalyticsRange range) {
    final window = range.window;
    if (window == null) return null;
    return DateTime.now().subtract(window).millisecondsSinceEpoch;
  }

  Future<AnalyticsData> load(AnalyticsRange range) async {
    final sets = await _dao.completedSets(sinceMs: _sinceMs(range));

    final muscleLoad = <Muscle, double>{};
    final contributions = <Muscle, Map<String, double>>{};
    final volumeByCategory = <MuscleCategory, double>{};
    final oneRmByExercise = <String, ExerciseOneRm>{};
    final days = <int>{};
    var totalVolume = 0.0;

    void attribute(Muscle muscle, String exerciseName, double load) {
      muscleLoad[muscle] = (muscleLoad[muscle] ?? 0) + load;
      final map = contributions.putIfAbsent(muscle, () => {});
      map[exerciseName] = (map[exerciseName] ?? 0) + load;
    }

    for (final s in sets) {
      // Load distribution: primary 100%, each secondary 50%.
      attribute(s.primaryMuscle, s.exerciseName, 1.0);
      for (final secondary in s.secondaryMuscles) {
        attribute(secondary, s.exerciseName, 0.5);
      }

      volumeByCategory[s.primaryMuscle.category] =
          (volumeByCategory[s.primaryMuscle.category] ?? 0) + s.volume;
      totalVolume += s.volume;

      final weight = s.weight ?? 0;
      final reps = s.reps ?? 0;
      if (weight > 0 && reps > 0) {
        final estimate = AnalyticsMath.brzycki1RM(weight, reps);
        final existing = oneRmByExercise[s.exerciseName];
        if (existing == null || estimate > existing.oneRm) {
          oneRmByExercise[s.exerciseName] = ExerciseOneRm(
            exerciseName: s.exerciseName,
            oneRm: estimate,
            weight: weight,
            reps: reps,
          );
        }
      }

      if (s.completedAt != null) {
        final d = DateTime.fromMillisecondsSinceEpoch(s.completedAt!);
        days.add(DateTime(d.year, d.month, d.day).millisecondsSinceEpoch);
      }
    }

    final contributionsByMuscle = contributions.map((muscle, byExercise) {
      final list = byExercise.entries
          .map((e) => MuscleContribution(exerciseName: e.key, sets: e.value))
          .toList()
        ..sort((a, b) => b.sets.compareTo(a.sets));
      return MapEntry(muscle, list);
    });

    final oneRms = oneRmByExercise.values.toList()
      ..sort((a, b) => b.oneRm.compareTo(a.oneRm));

    return AnalyticsData(
      muscleLoad: muscleLoad,
      muscleContributions: contributionsByMuscle,
      volumeByCategory: volumeByCategory,
      oneRms: oneRms,
      totalVolume: totalVolume,
      totalSets: sets.length,
      workoutDays: days.length,
    );
  }

  /// Day-resolution active days over the last ~12 months (consistency grid).
  Future<Set<DateTime>> activeDays() async {
    final since =
        DateTime.now().subtract(const Duration(days: 365)).millisecondsSinceEpoch;
    final times = await _dao.completedSessionTimes(sinceMs: since);
    return times.map((ms) {
      final d = DateTime.fromMillisecondsSinceEpoch(ms);
      return DateTime(d.year, d.month, d.day);
    }).toSet();
  }
}
