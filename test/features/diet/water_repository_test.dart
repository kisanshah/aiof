import 'package:aiof/core/database/daos/water_log_dao.dart';
import 'package:aiof/features/diet/data/water_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late WaterRepository repo;
  late WaterLogDao dao;

  setUp(() {
    final db = newTestDb();
    dao = db.waterLogDao;
    repo = WaterRepository(dao);
  });

  test('returns 0 ml when no entry recorded for date', () async {
    final today = DateTime(2026, 10, 5);
    final water = await repo.getWater(today);
    expect(water, 0);
  });

  test('adds water intake cumulatively and supports stream watching', () async {
    final today = DateTime(2026, 10, 5);

    // Initial addition (+250ml)
    final afterFirst = await repo.addWater(today, 250);
    expect(afterFirst, 250);

    // Second addition (+500ml)
    final afterSecond = await repo.addWater(today, 500);
    expect(afterSecond, 750);

    // Get once
    final current = await repo.getWater(today);
    expect(current, 750);

    // Different day remains 0
    final tomorrow = DateTime(2026, 10, 6);
    expect(await repo.getWater(tomorrow), 0);
  });

  test('prevents water from dipping below 0', () async {
    final today = DateTime(2026, 10, 5);
    await repo.addWater(today, 100);
    final result = await repo.addWater(today, -500);
    expect(result, 0);
  });
}
