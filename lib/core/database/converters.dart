import 'dart:convert';

import 'package:drift/drift.dart';

import '../enums/enums.dart';

/// Stores a `List<Muscle>` as a JSON array of enum names.
class MuscleListConverter extends TypeConverter<List<Muscle>, String> {
  const MuscleListConverter();

  @override
  List<Muscle> fromSql(String fromDb) {
    final decoded = (json.decode(fromDb) as List).cast<String>();
    return decoded
        .map((name) => Muscle.values.asNameMap()[name])
        .whereType<Muscle>()
        .toList();
  }

  @override
  String toSql(List<Muscle> value) =>
      json.encode(value.map((m) => m.name).toList());
}

/// Stores a `List<String>` (e.g. execution steps, form tips) as a JSON array.
class StringListConverter extends TypeConverter<List<String>, String> {
  const StringListConverter();

  @override
  List<String> fromSql(String fromDb) =>
      (json.decode(fromDb) as List).cast<String>();

  @override
  String toSql(List<String> value) => json.encode(value);
}

/// Stores a `List<int>` (e.g. suggested weekday numbers 1-7) as a JSON array.
class IntListConverter extends TypeConverter<List<int>, String> {
  const IntListConverter();

  @override
  List<int> fromSql(String fromDb) =>
      (json.decode(fromDb) as List).cast<int>();

  @override
  String toSql(List<int> value) => json.encode(value);
}
