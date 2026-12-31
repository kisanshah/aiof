import 'package:drift/drift.dart';

import '../../enums/enums.dart';
import '../app_database.dart';
import '../tables.dart';

part 'settings_dao.g.dart';

@DriftAccessor(tables: [UserSettings])
class SettingsDao extends DatabaseAccessor<AppDatabase> with _$SettingsDaoMixin {
  SettingsDao(super.db);

  /// The one and only settings row id.
  static const int singletonId = 1;

  /// Defaults written on first launch and by "reset to defaults".
  static UserSettingsCompanion defaults({int updatedAt = 0}) =>
      UserSettingsCompanion.insert(
        id: const Value(singletonId),
        themeMode: AppThemeMode.system,
        unitSystem: UnitSystem.metric,
        updatedAt: Value(updatedAt),
      );

  Future<UserSettingsEntry?> read() {
    return (select(userSettings)..where((t) => t.id.equals(singletonId)))
        .getSingleOrNull();
  }

  /// Emits on every settings change — the app's theme/unit listeners ride this.
  Stream<UserSettingsEntry?> watch() {
    return (select(userSettings)..where((t) => t.id.equals(singletonId)))
        .watchSingleOrNull();
  }

  /// Reads the row, creating it with [defaults] if this is the first launch.
  Future<UserSettingsEntry> readOrCreate({int now = 0}) async {
    final existing = await read();
    if (existing != null) return existing;
    await into(userSettings).insertOnConflictUpdate(defaults(updatedAt: now));
    return (await read())!;
  }

  /// Partial update of the singleton row. Ensures the row exists first so a
  /// preference written before any read on a fresh install isn't dropped.
  Future<void> save(UserSettingsCompanion patch, {int now = 0}) async {
    final ts = now > 0 ? now : DateTime.now().millisecondsSinceEpoch;
    await transaction(() async {
      await readOrCreate(now: ts);
      final stamped = patch.updatedAt.present
          ? patch
          : patch.copyWith(updatedAt: Value(ts));
      await (update(userSettings)..where((t) => t.id.equals(singletonId)))
          .write(stamped);
      await db.enqueueOutbox('user_settings', 'singleton', stamped.updatedAt.value);
    });
  }

  /// Deletes and re-inserts rather than upserting: an upsert only writes the
  /// columns present in the companion, so every field left at `Value.absent()`
  /// (the whole profile block, all the toggles) would survive the "reset".
  Future<void> resetToDefaults({int now = 0}) {
    final ts = now > 0 ? now : DateTime.now().millisecondsSinceEpoch;
    return transaction(() async {
      await (delete(userSettings)..where((t) => t.id.equals(singletonId))).go();
      await into(userSettings).insert(defaults(updatedAt: ts));
      await db.enqueueOutbox('user_settings', 'singleton', ts);
    });
  }
}
