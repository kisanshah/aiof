import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/enums/enums.dart';
import '../../data/body_repository.dart';
import '../../domain/body_models.dart';

/// Drives the Body page. Every mutation reloads the whole map rather than
/// patching state in place — the series are small and a reload keeps the
/// summary cards, chart and entry list from drifting out of sync.
@injectable
class BodyCubit extends Cubit<BodyState> {
  BodyCubit(this._repository) : super(const BodyState());

  final BodyRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true));
    final series = await _repository.allSeries(range: state.range);
    emit(state.copyWith(isLoading: false, series: series));
  }

  Future<void> setRange(BodyRange range) async {
    if (range == state.range) return;
    emit(state.copyWith(range: range));
    await load();
  }

  void selectType(MeasurementType type) =>
      emit(state.copyWith(selectedType: type));

  Future<void> log({
    required MeasurementType type,
    required double valueMetric,
    DateTime? day,
    String? note,
  }) async {
    await _repository.log(
      type: type,
      valueMetric: valueMetric,
      day: day,
      note: note,
    );
    await load();
  }

  Future<void> delete(String id) async {
    await _repository.delete(id);
    await load();
  }
}

class BodyState extends Equatable {
  const BodyState({
    this.isLoading = true,
    this.range = BodyRange.quarter,
    this.selectedType = MeasurementType.bodyweight,
    this.series = const {},
  });

  final bool isLoading;
  final BodyRange range;
  final MeasurementType selectedType;
  final Map<MeasurementType, MeasurementSeries> series;

  /// The charted series — never null, so the page can ask for its points and
  /// fall through to the empty state.
  MeasurementSeries get selected => seriesFor(selectedType);

  MeasurementSeries seriesFor(MeasurementType type) =>
      series[type] ?? MeasurementSeries(type: type);

  BodyState copyWith({
    bool? isLoading,
    BodyRange? range,
    MeasurementType? selectedType,
    Map<MeasurementType, MeasurementSeries>? series,
  }) {
    return BodyState(
      isLoading: isLoading ?? this.isLoading,
      range: range ?? this.range,
      selectedType: selectedType ?? this.selectedType,
      series: series ?? this.series,
    );
  }

  @override
  List<Object?> get props => [isLoading, range, selectedType, series];
}
