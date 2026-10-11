import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/history/data/history_repository.dart';
import 'package:aiof/features/history/domain/history_models.dart';
import 'package:aiof/features/workout/data/workout_repository.dart';
import 'package:aiof/features/workout/domain/active_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  const uuid = Uuid();
  late AppDatabase db;
  late WorkoutRepository workouts;
  late HistoryRepository history;

  setUp(() async {
    db = await seededTestDb();
    workouts = WorkoutRepository(
        db.sessionDao, db.templateDao, db.exerciseDao, uuid);
    history = HistoryRepository(db.sessionDao);
  });
  tearDown(() => db.close());

  /// Persists one completed session containing a single exercise whose sets are
  /// described by [sets] as (weight, reps) pairs.
  Future<String> completeSession({
    required String exerciseName,
    required List<(double, int)> sets,
    int daysAgo = 0,
    String title = 'Session',
  }) async {
    final session = await workouts.startQuickStart();
    final started = DateTime.now().subtract(Duration(days: daysAgo));
    session.title = title;
    session.startedAt = started.millisecondsSinceEpoch;
    session.exercises.add(
      ActiveExercise(
        id: uuid.v4(),
        name: exerciseName,
        primaryMuscle: Muscle.chest,
        equipment: Equipment.barbell,
        sets: [
          for (final (weight, reps) in sets)
            ActiveSet(
              id: uuid.v4(),
              actualWeight: weight,
              actualReps: reps,
              isCompleted: true,
              completedAt: started.millisecondsSinceEpoch,
            ),
        ],
      ),
    );
    await workouts.persist(session);
    await workouts.finish(
      session,
      completedAt: started
          .add(const Duration(minutes: 45))
          .millisecondsSinceEpoch,
    );
    return session.id;
  }

  group('loadHistory', () {
    test('is empty with nothing logged', () async {
      expect(await history.loadHistory(), isEmpty);
    });

    test('excludes the still-active session', () async {
      await workouts.startQuickStart();

      expect(await history.loadHistory(), isEmpty);
    });

    test('returns finished sessions newest first', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(60, 10)],
          daysAgo: 10,
          title: 'Older');
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(70, 10)],
          daysAgo: 1,
          title: 'Newer');

      final entries = await history.loadHistory();
      expect(entries.map((e) => e.title), ['Newer', 'Older']);
    });

    test('summarises volume, sets and exercise count', () async {
      await completeSession(
        exerciseName: 'Barbell Bench Press',
        sets: [(60, 10), (60, 8)],
      );

      final entry = (await history.loadHistory()).single;
      expect(entry.exerciseCount, 1);
      expect(entry.completedSetCount, 2);
      expect(entry.totalVolumeKg, closeTo(60 * 10 + 60 * 8, 1e-9));
    });

    test('duration spans start to completion', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press', sets: [(60, 10)]);

      final entry = (await history.loadHistory()).single;
      expect(entry.duration.inMinutes, 45);
    });

    test('topMuscles reflects what was trained', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press', sets: [(60, 10)]);

      final entry = (await history.loadHistory()).single;
      expect(entry.topMuscles, contains(Muscle.chest));
    });
  });

  group('date filter', () {
    test('a narrow window hides older sessions', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(60, 10)],
          daysAgo: 200,
          title: 'Ancient');
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(70, 10)],
          daysAgo: 2,
          title: 'Recent');

      final month = await history.loadHistory(filter: HistoryFilter.month);
      final all = await history.loadHistory(filter: HistoryFilter.all);

      expect(month.map((e) => e.title), ['Recent']);
      expect(all, hasLength(2));
    });

    test('the year window keeps a 200-day-old session', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(60, 10)],
          daysAgo: 200);

      expect(await history.loadHistory(filter: HistoryFilter.year),
          hasLength(1));
    });
  });

  group('personal records', () {
    test('the first session with a lift counts as a record', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press', sets: [(60, 10)]);

      final entry = (await history.loadHistory()).single;
      expect(entry.prExerciseNames, contains('Barbell Bench Press'));
      expect(entry.hasPersonalRecord, isTrue);
    });

    test('a heavier later session takes the record', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(60, 10)],
          daysAgo: 10,
          title: 'Light');
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(80, 10)],
          daysAgo: 1,
          title: 'Heavy');

      final entries = await history.loadHistory();
      final heavy = entries.firstWhere((e) => e.title == 'Heavy');
      final light = entries.firstWhere((e) => e.title == 'Light');

      expect(heavy.prExerciseNames, contains('Barbell Bench Press'));
      expect(light.prExerciseNames, contains('Barbell Bench Press'));
    });

    test('a lighter later session does not take the record', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(100, 5)],
          daysAgo: 10,
          title: 'Heavy');
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(50, 5)],
          daysAgo: 1,
          title: 'Light');

      final light = (await history.loadHistory())
          .firstWhere((e) => e.title == 'Light');

      expect(light.prExerciseNames, isEmpty);
      expect(light.hasPersonalRecord, isFalse);
    });

    test('records are tracked per exercise', () async {
      await completeSession(
          exerciseName: 'Barbell Bench Press',
          sets: [(100, 5)],
          daysAgo: 10,
          title: 'Bench');
      await completeSession(
          exerciseName: 'Barbell Squat',
          sets: [(80, 5)],
          daysAgo: 1,
          title: 'Squat');

      final squat = (await history.loadHistory())
          .firstWhere((e) => e.title == 'Squat');

      // A lighter squat is still that exercise's first record.
      expect(squat.prExerciseNames, contains('Barbell Squat'));
      expect(squat.prExerciseNames, isNot(contains('Barbell Bench Press')));
    });
  });

  group('loadDetail', () {
    test('returns the full exercise and set breakdown', () async {
      final id = await completeSession(
        exerciseName: 'Barbell Bench Press',
        sets: [(60, 10), (65, 8)],
      );

      final detail = await history.loadDetail(id);
      expect(detail, isNotNull);
      expect(detail!.exercises, hasLength(1));

      final exercise = detail.exercises.single;
      expect(exercise.name, 'Barbell Bench Press');
      expect(exercise.sets, hasLength(2));
      expect(exercise.completedSetCount, 2);
      expect(exercise.bestSet!.weightKg, 65);
    });

    test('is null for an unknown id', () async {
      expect(await history.loadDetail('nope'), isNull);
    });
  });

  group('deleteSession', () {
    test('removes the session from history', () async {
      final id = await completeSession(
          exerciseName: 'Barbell Bench Press', sets: [(60, 10)]);

      await history.deleteSession(id);

      expect(await history.loadHistory(), isEmpty);
      expect(await history.loadDetail(id), isNull);
    });
  });

  group('HistorySet volume rules', () {
    test('a skipped set contributes nothing', () {
      const skipped = HistorySet(
        setType: SetType.working,
        isCompleted: false,
        reps: 10,
        weightKg: 100,
      );

      expect(skipped.volumeKg, 0);
      expect(skipped.estimatedOneRm, 0);
    });

    test('a completed set uses weight × reps', () {
      const done = HistorySet(
        setType: SetType.working,
        isCompleted: true,
        reps: 10,
        weightKg: 60,
      );

      expect(done.volumeKg, 600);
      expect(done.estimatedOneRm, greaterThan(60));
    });
  });
}
