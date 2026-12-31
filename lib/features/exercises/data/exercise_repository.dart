import 'package:drift/drift.dart' show Value;
import 'package:injectable/injectable.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/exercise_dao.dart';
import '../../../core/database/daos/session_dao.dart';
import '../../../core/enums/enums.dart';

/// Read/write access to the master exercise catalog. Exposes the Drift row
/// [Exercise] directly as the presentation model (its fields are already typed
/// with the domain enums via converters).
@lazySingleton
class ExerciseRepository {
  ExerciseRepository(this._dao, this._sessionDao, this._uuid);

  final ExerciseDao _dao;
  final SessionDao _sessionDao;
  final Uuid _uuid;

  Stream<List<Exercise>> watchAll() => _dao.watchAll();

  Future<List<Exercise>> getByIds(List<String> ids) => _dao.getByIds(ids);

  Future<List<SessionSet>> completedSetsForExercise(String exerciseId) =>
      _sessionDao.completedSetsForExercise(exerciseId);

  Future<Exercise> createCustom({
    required String name,
    required Muscle primaryMuscle,
    List<Muscle> secondaryMuscles = const [],
    required Equipment equipment,
    TrackingType tracking = TrackingType.weightReps,
    String notes = '',
  }) async {
    final id = _uuid.v4();
    await _dao.insertOne(
      ExercisesCompanion.insert(
        id: id,
        name: name.trim(),
        primaryMuscle: primaryMuscle,
        secondaryMuscles: secondaryMuscles,
        category: primaryMuscle.category,
        equipment: equipment,
        executionSteps: const [],
        formTips: notes.trim().isEmpty ? const [] : [notes.trim()],
        createdAt: DateTime.now().millisecondsSinceEpoch,
        prepInstructions: const Value(''),
        isCustom: const Value(true),
        tracking: Value(tracking),
      ),
    );
    final rows = await _dao.getByIds([id]);
    return rows.first;
  }
}
