import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/analytics/data/analytics_repository.dart';
import 'package:aiof/features/analytics/domain/analytics_math.dart';
import 'package:aiof/features/analytics/domain/analytics_models.dart';
import 'package:aiof/features/workout/data/workout_repository.dart';
import 'package:aiof/features/workout/domain/active_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  group('AnalyticsMath.brzycki1RM', () {
    test('single rep returns the lifted weight', () {
      expect(AnalyticsMath.brzycki1RM(100, 1), 100);
    });
    test('estimates above the working weight for multi-rep sets', () {
      expect(AnalyticsMath.brzycki1RM(100, 10), closeTo(133.4, 0.5));
    });
    test('guards invalid input', () {
      expect(AnalyticsMath.brzycki1RM(0, 5), 0);
      expect(AnalyticsMath.brzycki1RM(80, 0), 0);
    });
  });

  group('AnalyticsRepository', () {
    late AppDatabase db;
    late WorkoutRepository workoutRepo;
    late AnalyticsRepository analytics;
    const uuid = Uuid();

    setUp(() async {
      db = await seededTestDb();
      workoutRepo =
          WorkoutRepository(db.sessionDao, db.templateDao, db.exerciseDao, uuid);
      analytics = AnalyticsRepository(db.analyticsDao);
    });
    tearDown(() => db.close());

    Future<void> logCompleted(
      String exerciseName,
      List<(double, int)> sets, {
      DateTime? at,
    }) async {
      final all = await db.exerciseDao.watchAll().first;
      final exercise = all.firstWhere((e) => e.name == exerciseName);
      final when = (at ?? DateTime.now()).millisecondsSinceEpoch;
      final session = ActiveSession(
        id: uuid.v4(),
        title: 'Workout',
        startedAt: when,
        exercises: [
          ActiveExercise(
            id: uuid.v4(),
            sourceExerciseId: exercise.id,
            name: exercise.name,
            primaryMuscle: exercise.primaryMuscle,
            secondaryMuscles: exercise.secondaryMuscles,
            equipment: exercise.equipment,
            sets: [
              for (final s in sets)
                ActiveSet(
                  id: uuid.v4(),
                  actualWeight: s.$1,
                  actualReps: s.$2,
                  isCompleted: true,
                  completedAt: when,
                ),
            ],
          ),
        ],
      );
      await workoutRepo.finish(session, completedAt: when);
    }

    test('distributes set-load 100% primary / 50% secondary', () async {
      // Bench press: primary chest, secondary triceps + front delts.
      await logCompleted('Barbell Bench Press', [(80, 8), (80, 8), (80, 8)]);
      final data = await analytics.load(AnalyticsRange.all);

      expect(data.totalSets, 3);
      expect(data.muscleLoad[Muscle.chest], 3.0);
      expect(data.muscleLoad[Muscle.triceps], 1.5);
      expect(data.muscleLoad[Muscle.frontDelts], 1.5);
      expect(data.volumeByCategory[MuscleCategory.chest], 80 * 8 * 3.0);
      expect(data.totalVolume, 80 * 8 * 3.0);
    });

    test('keeps the best 1RM estimate per exercise', () async {
      await logCompleted('Barbell Bench Press', [(80, 8), (100, 3)]);
      final data = await analytics.load(AnalyticsRange.all);
      final bench =
          data.oneRms.firstWhere((e) => e.exerciseName == 'Barbell Bench Press');
      expect(bench.oneRm, closeTo(AnalyticsMath.brzycki1RM(100, 3), 0.01));
      expect(bench.weight, 100);
      expect(bench.reps, 3);
    });

    test('timeframe filters out old sessions', () async {
      await logCompleted('Back Squat', [(100, 5)],
          at: DateTime.now().subtract(const Duration(days: 40)));

      expect((await analytics.load(AnalyticsRange.week)).totalSets, 0);
      expect((await analytics.load(AnalyticsRange.all)).totalSets, 1);
    });

    test('muscle contributions name the exercises', () async {
      await logCompleted('Barbell Bench Press', [(80, 8)]);
      final data = await analytics.load(AnalyticsRange.all);
      final chest = data.muscleContributions[Muscle.chest]!;
      expect(chest.single.exerciseName, 'Barbell Bench Press');
      expect(chest.single.sets, 1.0);
    });

    test('activeDays reflects completed sessions', () async {
      await logCompleted('Back Squat', [(100, 5)]);
      final days = await analytics.activeDays();
      expect(days.length, 1);
    });
  });
}
