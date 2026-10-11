import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/body/data/body_repository.dart';
import 'package:aiof/features/body/domain/body_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late AppDatabase db;
  late BodyRepository repo;

  setUp(() {
    db = newTestDb();
    repo = BodyRepository(db.bodyDao, const Uuid());
  });
  tearDown(() => db.close());

  DateTime daysAgo(int n) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).subtract(Duration(days: n));
  }

  group('logging', () {
    test('stores a point at local midnight', () async {
      await repo.log(type: MeasurementType.bodyweight, valueMetric: 82.5);

      final series = await repo.series(MeasurementType.bodyweight);
      expect(series.points, hasLength(1));

      final day = series.points.single.day;
      expect(day.hour, 0);
      expect(day.minute, 0);
      expect(day.second, 0);
    });

    test('a second log on the same day edits instead of duplicating', () async {
      await repo.log(type: MeasurementType.bodyweight, valueMetric: 80);
      await repo.log(type: MeasurementType.bodyweight, valueMetric: 81.2);

      final series = await repo.series(MeasurementType.bodyweight);
      expect(series.points, hasLength(1));
      expect(series.points.single.valueMetric, closeTo(81.2, 1e-9));
    });

    test('re-logging keeps the original row id', () async {
      await repo.log(type: MeasurementType.waist, valueMetric: 84);
      final firstId = (await repo.series(MeasurementType.waist)).points.single.id;

      await repo.log(type: MeasurementType.waist, valueMetric: 83);
      final secondId =
          (await repo.series(MeasurementType.waist)).points.single.id;

      expect(secondId, firstId);
    });

    test('different types on the same day coexist', () async {
      await repo.log(type: MeasurementType.bodyweight, valueMetric: 80);
      await repo.log(type: MeasurementType.waist, valueMetric: 84);

      expect((await repo.series(MeasurementType.bodyweight)).points, hasLength(1));
      expect((await repo.series(MeasurementType.waist)).points, hasLength(1));
    });

    test('a logged note is preserved', () async {
      await repo.log(
        type: MeasurementType.bodyweight,
        valueMetric: 80,
        note: 'post-workout',
      );

      expect(
        (await repo.series(MeasurementType.bodyweight)).points.single.note,
        'post-workout',
      );
    });
  });

  group('series', () {
    test('returns points oldest-first', () async {
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 82, day: daysAgo(0));
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 84, day: daysAgo(10));
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 83, day: daysAgo(5));

      final values = (await repo.series(MeasurementType.bodyweight))
          .points
          .map((p) => p.valueMetric)
          .toList();

      expect(values, [84, 83, 82]);
    });

    test('a range window drops older points', () async {
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 90, day: daysAgo(200));
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 82, day: daysAgo(5));

      final month =
          await repo.series(MeasurementType.bodyweight, range: BodyRange.month);
      final all =
          await repo.series(MeasurementType.bodyweight, range: BodyRange.all);

      expect(month.points, hasLength(1));
      expect(month.points.single.valueMetric, 82);
      expect(all.points, hasLength(2));
    });

    test('an untracked type yields an empty series, not an error', () async {
      final series = await repo.series(MeasurementType.leftCalf);

      expect(series.isEmpty, isTrue);
      expect(series.latest, isNull);
      expect(series.delta, isNull);
      expect(series.min, isNull);
      expect(series.max, isNull);
    });

    test('allSeries covers every type in one pass', () async {
      await repo.log(type: MeasurementType.bodyweight, valueMetric: 80);

      final all = await repo.allSeries();

      expect(all.keys, containsAll(MeasurementType.values));
      expect(all[MeasurementType.bodyweight]!.points, hasLength(1));
      expect(all[MeasurementType.hips]!.isEmpty, isTrue);
    });
  });

  group('derived trend figures', () {
    test('delta is latest minus first', () async {
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 85, day: daysAgo(20));
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 82, day: daysAgo(0));

      final series = await repo.series(MeasurementType.bodyweight);
      expect(series.delta, closeTo(-3, 1e-9));
    });

    test('a single point has a zero delta, not null', () async {
      await repo.log(type: MeasurementType.bodyweight, valueMetric: 80);

      final series = await repo.series(MeasurementType.bodyweight);
      expect(series.delta, 0);
      expect(series.min, 80);
      expect(series.max, 80);
    });

    test('min and max span the whole window', () async {
      for (final (day, value) in [(20, 85.0), (10, 79.0), (0, 82.0)]) {
        await repo.log(
          type: MeasurementType.bodyweight,
          valueMetric: value,
          day: daysAgo(day),
        );
      }

      final series = await repo.series(MeasurementType.bodyweight);
      expect(series.min, 79);
      expect(series.max, 85);
      expect(series.latest!.valueMetric, 82);
    });
  });

  group('deletion and lookups', () {
    test('delete removes exactly one point', () async {
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 80, day: daysAgo(1));
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 81, day: daysAgo(0));

      final target = (await repo.series(MeasurementType.bodyweight)).points.first;
      await repo.delete(target.id);

      final series = await repo.series(MeasurementType.bodyweight);
      expect(series.points, hasLength(1));
      expect(series.points.single.valueMetric, 81);
    });

    test('latestBodyweightKg returns the newest sample', () async {
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 85, day: daysAgo(30));
      await repo.log(
          type: MeasurementType.bodyweight, valueMetric: 81, day: daysAgo(1));

      expect(await repo.latestBodyweightKg(), 81);
    });

    test('latestBodyweightKg is null with nothing logged', () async {
      expect(await repo.latestBodyweightKg(), isNull);
    });

    test('latestBodyweightKg ignores other measurement types', () async {
      await repo.log(type: MeasurementType.waist, valueMetric: 84);

      expect(await repo.latestBodyweightKg(), isNull);
    });
  });

  group('MeasurementType semantics', () {
    test('only body fat is a percentage', () {
      expect(MeasurementType.bodyFat.unit, MeasurementUnit.percent);
      expect(MeasurementType.bodyweight.unit, MeasurementUnit.weight);
      expect(MeasurementType.waist.unit, MeasurementUnit.length);
      expect(MeasurementType.leftArm.unit, MeasurementUnit.length);
    });

    test('lowerIsBetter flags the two shrink targets', () {
      expect(MeasurementType.bodyFat.lowerIsBetter, isTrue);
      expect(MeasurementType.waist.lowerIsBetter, isTrue);
      expect(MeasurementType.chest.lowerIsBetter, isFalse);
      expect(MeasurementType.bodyweight.lowerIsBetter, isFalse);
    });
  });
}
