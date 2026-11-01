import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../app_database.dart';
import '../tables.dart';

part 'meta_dao.g.dart';

/// Key/value access to [AppMeta] — small facts the app keeps about itself
/// (currently the imported exercise catalog's version).
@lazySingleton
@DriftAccessor(tables: [AppMeta])
class MetaDao extends DatabaseAccessor<AppDatabase> with _$MetaDaoMixin {
  MetaDao(super.db);

  Future<String?> get(String key) async {
    final row = await (select(appMeta)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> set(String key, String value) {
    return into(appMeta).insertOnConflictUpdate(
      AppMetaCompanion.insert(
        key: key,
        value: value,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }

  Future<void> remove(String key) =>
      (delete(appMeta)..where((t) => t.key.equals(key))).go();
}
