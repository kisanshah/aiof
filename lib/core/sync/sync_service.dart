import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../auth/auth_service.dart';
import '../config/supabase_config.dart';
import '../database/app_database.dart';
import '../database/daos/meta_dao.dart';
import '../database/daos/settings_dao.dart';
import '../enums/enums.dart';

/// Bidirectional offline-first sync engine between Drift and Supabase Postgres.
///
/// Push drains `sync_outbox` in topological parent-before-child order.
/// Pull fetches rows with `synced_at > last_pulled_at` and merges using
/// last-write-wins on `updatedAt`.
@lazySingleton
class SyncService {
  SyncService(this._db, this._auth, this._meta);

  final AppDatabase _db;
  final AuthService _auth;
  final MetaDao _meta;

  static const String _cursorKey = 'sync_last_pulled_at';
  bool _syncing = false;

  /// Topological push/pull order: parents before children so Postgres FKs hold.
  static const List<String> _tableOrder = [
    'user_settings',
    'exercises',
    'foods',
    'body_measurements',
    'diet_goals',
    'meal_logs',
    'routine_templates',
    'template_exercises',
    'template_sets',
    'workout_sessions',
    'session_exercises',
    'session_sets',
  ];

  Future<int> pendingOutboxCount() async {
    final count = _db.syncOutbox.rowId.count();
    final query = _db.selectOnly(_db.syncOutbox)..addColumns([count]);
    return (await query.getSingle()).read(count) ?? 0;
  }

  /// Runs a single-flight push-then-pull sync. Returns `false` if skipped
  /// (unconfigured, offline/no session, or already syncing).
  Future<bool> sync() async {
    if (_syncing || !SupabaseConfig.isConfigured) return false;
    final user = _auth.currentUser;
    if (user == null) return false;

    final SupabaseClient client;
    try {
      client = Supabase.instance.client;
    } catch (_) {
      return false;
    }

    _syncing = true;
    try {
      await _pushOutbox(client, user.id);
      await _pullAll(client);
      return true;
    } finally {
      _syncing = false;
    }
  }

  Future<void> _pushOutbox(SupabaseClient client, String userId) async {
    final entries = await _db.select(_db.syncOutbox).get();
    if (entries.isEmpty) return;

    final byTable = <String, List<SyncOutboxEntry>>{};
    for (final e in entries) {
      byTable.putIfAbsent(e.entityTable, () => []).add(e);
    }

    for (final table in _tableOrder) {
      final items = byTable[table];
      if (items == null || items.isEmpty) continue;

      final payload = await _buildPushPayload(table, userId, items);
      if (payload.isNotEmpty) {
        final conflictCol = table == 'user_settings' ? 'user_id' : 'id';
        await client.from(table).upsert(payload, onConflict: conflictCol);
      }

      // Remove pushed entries only if updatedAt has not advanced mid-request.
      await _db.transaction(() async {
        for (final item in items) {
          await (_db.delete(_db.syncOutbox)
                ..where((t) =>
                    t.entityTable.equals(item.entityTable) &
                    t.rowId.equals(item.rowId) &
                    t.updatedAt.equals(item.updatedAt)))
              .go();
        }
      });
    }
  }

  Future<List<Map<String, dynamic>>> _buildPushPayload(
    String table,
    String userId,
    List<SyncOutboxEntry> items,
  ) async {
    final ids = [for (final i in items) i.rowId];
    switch (table) {
      case 'user_settings':
        final row = await _db.settingsDao.read();
        if (row == null) return const [];
        return [
          {
            'user_id': userId,
            'theme_mode': row.themeMode.name,
            'unit_system': row.unitSystem.name,
            'rest_timer_seconds': row.restTimerSeconds,
            'auto_start_rest_timer': row.autoStartRestTimer,
            'haptics_enabled': row.hapticsEnabled,
            'weekly_workout_goal': row.weeklyWorkoutGoal,
            'notifications_enabled': row.notificationsEnabled,
            'rest_timer_alert_enabled': row.restTimerAlertEnabled,
            'display_name': row.displayName,
            'height_cm': row.heightCm,
            'birth_year': row.birthYear,
            'gender': row.gender?.name,
            'updated_at': row.updatedAt,
          }
        ];
      case 'exercises':
        final rows = await (_db.select(_db.exercises)
              ..where((t) => t.id.isIn(ids) & t.isCustom.equals(true)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'name': r.name,
              'primary_muscle': r.primaryMuscle.name,
              'secondary_muscles': [for (final m in r.secondaryMuscles) m.name],
              'category': r.category.name,
              'equipment': r.equipment.name,
              'prep_instructions': r.prepInstructions,
              'execution_steps': r.executionSteps,
              'form_tips': r.formTips,
              'is_custom': r.isCustom,
              'created_at': r.createdAt,
              'tracking': r.tracking.name,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'foods':
        final rows = await (_db.select(_db.foods)
              ..where((t) => t.id.isIn(ids) & t.isCustom.equals(true)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'name': r.name,
              'brand': r.brand,
              'category': r.category.name,
              'serving_label': r.servingLabel,
              'serving_grams': r.servingGrams,
              'calories': r.calories,
              'protein': r.protein,
              'carbs': r.carbs,
              'fat': r.fat,
              'fiber': r.fiber,
              'portion_label': r.portionLabel,
              'portion_grams': r.portionGrams,
              'is_custom': r.isCustom,
              'created_at': r.createdAt,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'body_measurements':
        final rows = await (_db.select(_db.bodyMeasurements)
              ..where((t) => t.id.isIn(ids)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'type': r.type.name,
              'value': r.value,
              'note': r.note,
              'measured_at': r.measuredAt,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'diet_goals':
        final rows =
            await (_db.select(_db.dietGoals)..where((t) => t.id.isIn(ids))).get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'direction': r.direction.name,
              'maintenance_calories': r.maintenanceCalories,
              'target_calories': r.targetCalories,
              'protein_grams': r.proteinGrams,
              'carbs_grams': r.carbsGrams,
              'fat_grams': r.fatGrams,
              'activity_level': r.activityLevel.name,
              'weight_kg': r.weightKg,
              'height_cm': r.heightCm,
              'age': r.age,
              'gender': r.gender.name,
              'created_at': r.createdAt,
              'updated_at': r.updatedAt,
              'is_active': r.isActive,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'meal_logs':
        final rows =
            await (_db.select(_db.mealLogs)..where((t) => t.id.isIn(ids))).get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'date': r.date,
              'meal_type': r.mealType.name,
              'food_id': r.foodId,
              'food_name': r.foodName,
              'serving_label': r.servingLabel,
              'servings': r.servings,
              'calories': r.calories,
              'protein': r.protein,
              'carbs': r.carbs,
              'fat': r.fat,
              'created_at': r.createdAt,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'routine_templates':
        final rows = await (_db.select(_db.routineTemplates)
              ..where((t) => t.id.isIn(ids)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'title': r.title,
              'suggested_days': r.suggestedDays,
              'notes': r.notes,
              'sort_order': r.sortOrder,
              'created_at': r.createdAt,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'template_exercises':
        final rows = await (_db.select(_db.templateExercises)
              ..where((t) => t.id.isIn(ids)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'template_id': r.templateId,
              'exercise_id': r.exerciseId,
              'order_index': r.orderIndex,
              'notes': r.notes,
              'tracking': r.tracking.name,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'template_sets':
        final rows = await (_db.select(_db.templateSets)
              ..where((t) => t.id.isIn(ids)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'template_exercise_id': r.templateExerciseId,
              'order_index': r.orderIndex,
              'set_type': r.setType.name,
              'target_reps': r.targetReps,
              'target_weight': r.targetWeight,
              'target_seconds': r.targetSeconds,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'workout_sessions':
        final rows = await (_db.select(_db.workoutSessions)
              ..where((t) => t.id.isIn(ids)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'title': r.title,
              'template_id': r.templateId,
              'status': r.status.name,
              'started_at': r.startedAt,
              'completed_at': r.completedAt,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'session_exercises':
        final rows = await (_db.select(_db.sessionExercises)
              ..where((t) => t.id.isIn(ids)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'session_id': r.sessionId,
              'source_exercise_id': r.sourceExerciseId,
              'name': r.name,
              'primary_muscle': r.primaryMuscle.name,
              'secondary_muscles': [for (final m in r.secondaryMuscles) m.name],
              'equipment': r.equipment.name,
              'order_index': r.orderIndex,
              'tracking': r.tracking.name,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      case 'session_sets':
        final rows = await (_db.select(_db.sessionSets)
              ..where((t) => t.id.isIn(ids)))
            .get();
        return [
          for (final r in rows)
            {
              'id': r.id,
              'user_id': userId,
              'session_exercise_id': r.sessionExerciseId,
              'order_index': r.orderIndex,
              'set_type': r.setType.name,
              'target_reps': r.targetReps,
              'target_weight': r.targetWeight,
              'target_seconds': r.targetSeconds,
              'actual_reps': r.actualReps,
              'actual_weight': r.actualWeight,
              'actual_seconds': r.actualSeconds,
              'is_completed': r.isCompleted,
              'completed_at': r.completedAt,
              'updated_at': r.updatedAt,
              'deleted_at': r.deletedAt,
            }
        ];
      default:
        return const [];
    }
  }

  Future<void> _pullAll(SupabaseClient client) async {
    final lastPulled = await _meta.get(_cursorKey);
    var maxSyncedAt = lastPulled;

    for (final table in _tableOrder) {
      var query = client.from(table).select();
      if (lastPulled != null) {
        query = query.gt('synced_at', lastPulled);
      }
      final rows = await query.order('synced_at', ascending: true);
      if (rows.isEmpty) continue;

      await _db.transaction(() async {
        for (final raw in rows) {
          final syncedAt = raw['synced_at'] as String?;
          if (syncedAt != null &&
              (maxSyncedAt == null || syncedAt.compareTo(maxSyncedAt!) > 0)) {
            maxSyncedAt = syncedAt;
          }
          await _applyRemoteRow(table, raw);
        }
      });
    }

    if (maxSyncedAt != null && maxSyncedAt != lastPulled) {
      await _meta.set(_cursorKey, maxSyncedAt!);
    }
  }

  Future<void> _applyRemoteRow(String table, Map<String, dynamic> r) async {
    final remoteUpdated = (r['updated_at'] as num).toInt();
    switch (table) {
      case 'user_settings':
        final local = await _db.settingsDao.read();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.userSettings).insertOnConflictUpdate(
              UserSettingsCompanion(
                id: const Value(SettingsDao.singletonId),
                themeMode: Value(AppThemeMode.values.byName(r['theme_mode'] as String)),
                unitSystem: Value(UnitSystem.values.byName(r['unit_system'] as String)),
                restTimerSeconds: Value((r['rest_timer_seconds'] as num).toInt()),
                autoStartRestTimer: Value(r['auto_start_rest_timer'] as bool),
                hapticsEnabled: Value(r['haptics_enabled'] as bool),
                weeklyWorkoutGoal: Value((r['weekly_workout_goal'] as num).toInt()),
                notificationsEnabled: Value(r['notifications_enabled'] as bool),
                restTimerAlertEnabled: Value(r['rest_timer_alert_enabled'] as bool),
                displayName: Value(r['display_name'] as String?),
                heightCm: Value((r['height_cm'] as num?)?.toDouble()),
                birthYear: Value((r['birth_year'] as num?)?.toInt()),
                gender: Value(
                  r['gender'] == null
                      ? null
                      : Gender.values.byName(r['gender'] as String),
                ),
                updatedAt: Value(remoteUpdated),
              ),
            );
      case 'exercises':
        final id = r['id'] as String;
        final local = await (_db.select(_db.exercises)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.exercises).insertOnConflictUpdate(
              ExercisesCompanion.insert(
                id: id,
                name: r['name'] as String,
                primaryMuscle: Muscle.values.byName(r['primary_muscle'] as String),
                secondaryMuscles: [
                  for (final m in (r['secondary_muscles'] as List))
                    Muscle.values.byName(m as String),
                ],
                category: MuscleCategory.values.byName(r['category'] as String),
                equipment: Equipment.values.byName(r['equipment'] as String),
                prepInstructions: Value((r['prep_instructions'] as String?) ?? ''),
                executionSteps: (r['execution_steps'] as List).cast<String>(),
                formTips: (r['form_tips'] as List).cast<String>(),
                isCustom: Value((r['is_custom'] as bool?) ?? true),
                createdAt: (r['created_at'] as num).toInt(),
                tracking: Value(TrackingType.values.byName(r['tracking'] as String)),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'foods':
        final id = r['id'] as String;
        final local = await (_db.select(_db.foods)..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.foods).insertOnConflictUpdate(
              FoodsCompanion.insert(
                id: id,
                name: r['name'] as String,
                brand: Value(r['brand'] as String?),
                category: FoodCategory.values.byName(r['category'] as String),
                servingLabel: r['serving_label'] as String,
                servingGrams: Value((r['serving_grams'] as num?)?.toDouble()),
                calories: (r['calories'] as num).toDouble(),
                protein: (r['protein'] as num).toDouble(),
                carbs: (r['carbs'] as num).toDouble(),
                fat: (r['fat'] as num).toDouble(),
                fiber: Value((r['fiber'] as num?)?.toDouble()),
                portionLabel: Value(r['portion_label'] as String?),
                portionGrams: Value((r['portion_grams'] as num?)?.toDouble()),
                isCustom: Value((r['is_custom'] as bool?) ?? true),
                createdAt: (r['created_at'] as num).toInt(),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'body_measurements':
        final id = r['id'] as String;
        final local = await (_db.select(_db.bodyMeasurements)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.bodyMeasurements).insertOnConflictUpdate(
              BodyMeasurementsCompanion.insert(
                id: id,
                type: MeasurementType.values.byName(r['type'] as String),
                value: (r['value'] as num).toDouble(),
                note: Value(r['note'] as String?),
                measuredAt: (r['measured_at'] as num).toInt(),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'diet_goals':
        final id = r['id'] as String;
        final local = await (_db.select(_db.dietGoals)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.dietGoals).insertOnConflictUpdate(
              DietGoalsCompanion.insert(
                id: id,
                direction: GoalDirection.values.byName(r['direction'] as String),
                maintenanceCalories: (r['maintenance_calories'] as num).toInt(),
                targetCalories: (r['target_calories'] as num).toInt(),
                proteinGrams: (r['protein_grams'] as num).toInt(),
                carbsGrams: (r['carbs_grams'] as num).toInt(),
                fatGrams: (r['fat_grams'] as num).toInt(),
                activityLevel:
                    ActivityLevel.values.byName(r['activity_level'] as String),
                weightKg: (r['weight_kg'] as num).toDouble(),
                heightCm: (r['height_cm'] as num).toDouble(),
                age: (r['age'] as num).toInt(),
                gender: Gender.values.byName(r['gender'] as String),
                createdAt: (r['created_at'] as num).toInt(),
                updatedAt: remoteUpdated,
                isActive: Value((r['is_active'] as bool?) ?? true),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'meal_logs':
        final id = r['id'] as String;
        final local = await (_db.select(_db.mealLogs)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.mealLogs).insertOnConflictUpdate(
              MealLogsCompanion.insert(
                id: id,
                date: r['date'] as String,
                mealType: MealType.values.byName(r['meal_type'] as String),
                foodId: Value(r['food_id'] as String?),
                foodName: r['food_name'] as String,
                servingLabel: r['serving_label'] as String,
                servings: (r['servings'] as num).toDouble(),
                calories: (r['calories'] as num).toDouble(),
                protein: (r['protein'] as num).toDouble(),
                carbs: (r['carbs'] as num).toDouble(),
                fat: (r['fat'] as num).toDouble(),
                createdAt: (r['created_at'] as num).toInt(),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'routine_templates':
        final id = r['id'] as String;
        final local = await (_db.select(_db.routineTemplates)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.routineTemplates).insertOnConflictUpdate(
              RoutineTemplatesCompanion.insert(
                id: id,
                title: r['title'] as String,
                suggestedDays: (r['suggested_days'] as List).cast<int>(),
                notes: Value(r['notes'] as String?),
                sortOrder: Value((r['sort_order'] as num?)?.toInt() ?? 0),
                createdAt: (r['created_at'] as num).toInt(),
                updatedAt: remoteUpdated,
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'template_exercises':
        final id = r['id'] as String;
        final local = await (_db.select(_db.templateExercises)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.templateExercises).insertOnConflictUpdate(
              TemplateExercisesCompanion.insert(
                id: id,
                templateId: r['template_id'] as String,
                exerciseId: r['exercise_id'] as String,
                orderIndex: (r['order_index'] as num).toInt(),
                notes: Value(r['notes'] as String?),
                tracking: Value(TrackingType.values.byName(r['tracking'] as String)),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'template_sets':
        final id = r['id'] as String;
        final local = await (_db.select(_db.templateSets)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.templateSets).insertOnConflictUpdate(
              TemplateSetsCompanion.insert(
                id: id,
                templateExerciseId: r['template_exercise_id'] as String,
                orderIndex: (r['order_index'] as num).toInt(),
                setType: SetType.values.byName(r['set_type'] as String),
                targetReps: Value((r['target_reps'] as num?)?.toInt()),
                targetWeight: Value((r['target_weight'] as num?)?.toDouble()),
                targetSeconds: Value((r['target_seconds'] as num?)?.toInt()),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'workout_sessions':
        final id = r['id'] as String;
        final local = await (_db.select(_db.workoutSessions)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.workoutSessions).insertOnConflictUpdate(
              WorkoutSessionsCompanion.insert(
                id: id,
                title: r['title'] as String,
                templateId: Value(r['template_id'] as String?),
                status: SessionStatus.values.byName(r['status'] as String),
                startedAt: (r['started_at'] as num).toInt(),
                completedAt: Value((r['completed_at'] as num?)?.toInt()),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'session_exercises':
        final id = r['id'] as String;
        final local = await (_db.select(_db.sessionExercises)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.sessionExercises).insertOnConflictUpdate(
              SessionExercisesCompanion.insert(
                id: id,
                sessionId: r['session_id'] as String,
                sourceExerciseId: Value(r['source_exercise_id'] as String?),
                name: r['name'] as String,
                primaryMuscle: Muscle.values.byName(r['primary_muscle'] as String),
                secondaryMuscles: [
                  for (final m in (r['secondary_muscles'] as List))
                    Muscle.values.byName(m as String),
                ],
                equipment: Equipment.values.byName(r['equipment'] as String),
                orderIndex: (r['order_index'] as num).toInt(),
                tracking: Value(TrackingType.values.byName(r['tracking'] as String)),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
      case 'session_sets':
        final id = r['id'] as String;
        final local = await (_db.select(_db.sessionSets)
              ..where((t) => t.id.equals(id)))
            .getSingleOrNull();
        if (local != null && local.updatedAt > remoteUpdated) return;
        await _db.into(_db.sessionSets).insertOnConflictUpdate(
              SessionSetsCompanion.insert(
                id: id,
                sessionExerciseId: r['session_exercise_id'] as String,
                orderIndex: (r['order_index'] as num).toInt(),
                setType: SetType.values.byName(r['set_type'] as String),
                targetReps: Value((r['target_reps'] as num?)?.toInt()),
                targetWeight: Value((r['target_weight'] as num?)?.toDouble()),
                targetSeconds: Value((r['target_seconds'] as num?)?.toInt()),
                actualReps: Value((r['actual_reps'] as num?)?.toInt()),
                actualWeight: Value((r['actual_weight'] as num?)?.toDouble()),
                actualSeconds: Value((r['actual_seconds'] as num?)?.toInt()),
                isCompleted: Value((r['is_completed'] as bool?) ?? false),
                completedAt: Value((r['completed_at'] as num?)?.toInt()),
                updatedAt: Value(remoteUpdated),
                deletedAt: Value((r['deleted_at'] as num?)?.toInt()),
              ),
            );
    }
  }

  /// Wipes all user-owned local data (preserving bundled exercise/food catalogs)
  /// for sign-out or "replace local with cloud" on account switch.
  Future<void> clearLocalUserData() async {
    await _db.transaction(() async {
      await _db.delete(_db.sessionSets).go();
      await _db.delete(_db.sessionExercises).go();
      await _db.delete(_db.workoutSessions).go();
      await _db.delete(_db.templateSets).go();
      await _db.delete(_db.templateExercises).go();
      await _db.delete(_db.routineTemplates).go();
      await _db.delete(_db.bodyMeasurements).go();
      await _db.delete(_db.dietGoals).go();
      await _db.delete(_db.mealLogs).go();
      await (_db.delete(_db.exercises)..where((t) => t.isCustom.equals(true))).go();
      await (_db.delete(_db.foods)..where((t) => t.isCustom.equals(true))).go();
      await _db.delete(_db.syncOutbox).go();
      await _db.settingsDao.resetToDefaults(now: 0);
      await _db.delete(_db.syncOutbox).go(); // resetToDefaults enqueues singleton
      await _meta.remove(_cursorKey);
    });
  }

  /// Re-queues all existing local user rows into `sync_outbox` for merging
  /// local data into an existing account.
  Future<void> requeueAllForMerge() async {
    await _db.transaction(() async {
      await _db.customStatement(
          "INSERT OR IGNORE INTO sync_outbox (entity_table, row_id, updated_at) "
          "SELECT 'exercises', id, updated_at FROM exercises WHERE is_custom = 1");
      await _db.customStatement(
          "INSERT OR IGNORE INTO sync_outbox (entity_table, row_id, updated_at) "
          "SELECT 'foods', id, updated_at FROM foods WHERE is_custom = 1");
      for (final tbl in const [
        'routine_templates',
        'template_exercises',
        'template_sets',
        'workout_sessions',
        'session_exercises',
        'session_sets',
        'body_measurements',
        'diet_goals',
        'meal_logs',
      ]) {
        await _db.customStatement(
            "INSERT OR IGNORE INTO sync_outbox (entity_table, row_id, updated_at) "
            "SELECT '$tbl', id, updated_at FROM $tbl");
      }
      await _db.customStatement(
          "INSERT OR IGNORE INTO sync_outbox (entity_table, row_id, updated_at) "
          "SELECT 'user_settings', 'singleton', updated_at FROM user_settings");
      await _meta.remove(_cursorKey);
    });
  }
}
