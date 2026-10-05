import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';

import '../../../core/database/daos/water_log_dao.dart';

@lazySingleton
class WaterRepository {
  WaterRepository(this._dao);

  final WaterLogDao _dao;

  static String formatDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  /// Watches water logged for a specific date in ml.
  Stream<int> watchWater(DateTime date) {
    return _dao.watchWaterForDate(formatDate(date)).map((entry) => entry?.amountMl ?? 0);
  }

  /// Gets water logged for a specific date in ml once.
  Future<int> getWater(DateTime date) async {
    final entry = await _dao.getWaterForDate(formatDate(date));
    return entry?.amountMl ?? 0;
  }

  /// Adds [deltaMl] (or subtracts) to daily water intake.
  Future<int> addWater(DateTime date, int deltaMl) {
    return _dao.addWater(formatDate(date), deltaMl);
  }
}
