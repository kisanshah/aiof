import 'package:aiof/core/auth/auth_service.dart';
import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/database/daos/meta_dao.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/core/sync/sync_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late SyncService syncService;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    syncService = SyncService(db, AuthService(), MetaDao(db));
  });

  tearDown(() async {
    await db.close();
  });

  test('soft delete hides row from DAO reads and enqueues sync_outbox', () async {
    await db.bodyDao.upsert(
      BodyMeasurementsCompanion.insert(
        id: 'm1',
        type: MeasurementType.bodyweight,
        value: 72.5,
        measuredAt: 1000,
        updatedAt: const Value(1000),
      ),
    );
    expect(await db.bodyDao.all(), hasLength(1));
    expect(await syncService.pendingOutboxCount(), 1);

    await db.bodyDao.deleteById('m1');
    expect(await db.bodyDao.all(), isEmpty);
    expect(await syncService.pendingOutboxCount(), 1);
  });

  test('outbox deduplicates repeated edits to the same row', () async {
    await db.enqueueOutbox('meal_logs', 'row-1', 100);
    await db.enqueueOutbox('meal_logs', 'row-1', 250);

    final rows = await db.select(db.syncOutbox).get();
    expect(rows, hasLength(1));
    expect(rows.single.updatedAt, 250);
  });

  test('clearLocalUserData wipes user rows and preserves bundled catalogs', () async {
    await db.exerciseDao.insertAll([
      ExercisesCompanion.insert(
        id: 'bundled-1',
        name: 'Bench Press',
        primaryMuscle: Muscle.chest,
        secondaryMuscles: const [],
        category: MuscleCategory.chest,
        equipment: Equipment.barbell,
        executionSteps: const [],
        formTips: const [],
        isCustom: const Value(false),
        createdAt: 100,
      ),
    ]);
    await db.exerciseDao.insertOne(
      ExercisesCompanion.insert(
        id: 'custom-1',
        name: 'My Custom Press',
        primaryMuscle: Muscle.chest,
        secondaryMuscles: const [],
        category: MuscleCategory.chest,
        equipment: Equipment.dumbbell,
        executionSteps: const [],
        formTips: const [],
        isCustom: const Value(true),
        createdAt: 200,
      ),
    );

    await syncService.clearLocalUserData();

    final remaining = await db.exerciseDao.getAll();
    expect(remaining.map((e) => e.id), ['bundled-1']);
    expect(await syncService.pendingOutboxCount(), 0);
  });
}
