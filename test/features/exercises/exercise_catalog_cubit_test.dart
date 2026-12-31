import 'package:aiof/core/database/app_database.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/features/exercises/data/exercise_repository.dart';
import 'package:aiof/features/exercises/presentation/cubit/exercise_catalog_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late AppDatabase db;
  late ExerciseCatalogCubit cubit;

  setUp(() async {
    db = await seededTestDb();
    cubit = ExerciseCatalogCubit(
      ExerciseRepository(db.exerciseDao, db.sessionDao, const Uuid()),
    );
    await cubit.stream.firstWhere((s) => !s.loading);
  });
  tearDown(() async {
    await cubit.close();
    await db.close();
  });

  test('loads the full catalog', () {
    expect(cubit.state.all.length, greaterThanOrEqualTo(50));
    expect(cubit.state.filtered.length, cubit.state.all.length);
  });

  test('filters by muscle category', () {
    cubit.toggleCategory(MuscleCategory.chest);
    expect(cubit.state.filtered, isNotEmpty);
    expect(cubit.state.filtered.every((e) => e.category == MuscleCategory.chest), true);
  });

  test('filters by equipment', () {
    cubit.toggleEquipment(Equipment.barbell);
    expect(cubit.state.filtered.every((e) => e.equipment == Equipment.barbell), true);
  });

  test('searches by name', () {
    cubit.search('bench');
    expect(cubit.state.filtered, isNotEmpty);
    expect(cubit.state.filtered.any((e) => e.name.toLowerCase().contains('bench')), true);
  });

  test('toggling the same category clears it', () {
    cubit.toggleCategory(MuscleCategory.legs);
    expect(cubit.state.category, MuscleCategory.legs);
    cubit.toggleCategory(MuscleCategory.legs);
    expect(cubit.state.category, isNull);
  });

  test('clearFilters resets query and filters', () {
    cubit.search('bench');
    cubit.toggleEquipment(Equipment.barbell);
    cubit.clearFilters();
    expect(cubit.state.query, '');
    expect(cubit.state.equipment, isNull);
    expect(cubit.state.filtered.length, cubit.state.all.length);
  });
}
