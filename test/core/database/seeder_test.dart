import 'package:aiof/core/database/seed/database_seeder.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_helpers.dart';

void main() {
  test('seeder populates the catalog once and is idempotent', () async {
    final db = await seededTestDb();
    addTearDown(db.close);

    final first = await db.exerciseDao.countAll();
    expect(first, greaterThanOrEqualTo(50));

    final foodCount = await db.foodDao.countAll();
    expect(foodCount, greaterThanOrEqualTo(30));

    // Running again must not duplicate.
    await DatabaseSeeder(db.exerciseDao, db.foodDao).ensureSeeded();
    expect(await db.exerciseDao.countAll(), first);
    expect(await db.foodDao.countAll(), foodCount);

    // Every muscle category is represented.
    final all = await db.exerciseDao.watchAll().first;
    final categories = all.map((e) => e.category).toSet();
    expect(categories, containsAll(MuscleCategory.values));
  });
}
