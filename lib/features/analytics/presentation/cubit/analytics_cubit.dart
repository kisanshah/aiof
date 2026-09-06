import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../data/analytics_repository.dart';
import '../../domain/analytics_models.dart';

@injectable
class AnalyticsCubit extends Cubit<AnalyticsState> {
  AnalyticsCubit(this._repository) : super(const AnalyticsState());

  final AnalyticsRepository _repository;

  Future<void> load([AnalyticsRange? range]) async {
    final selected = range ?? state.range;
    emit(state.copyWith(loading: true, range: selected));
    final data = await _repository.load(selected);
    final activeDays = await _repository.activeDays();
    emit(state.copyWith(loading: false, data: data, activeDays: activeDays));
  }

  void setRange(AnalyticsRange range) => load(range);
}

class AnalyticsState extends Equatable {
  const AnalyticsState({
    this.range = AnalyticsRange.month,
    this.data = AnalyticsData.empty,
    this.activeDays = const {},
    this.loading = true,
  });

  final AnalyticsRange range;
  final AnalyticsData data;
  final Set<DateTime> activeDays;
  final bool loading;

  AnalyticsState copyWith({
    AnalyticsRange? range,
    AnalyticsData? data,
    Set<DateTime>? activeDays,
    bool? loading,
  }) {
    return AnalyticsState(
      range: range ?? this.range,
      data: data ?? this.data,
      activeDays: activeDays ?? this.activeDays,
      loading: loading ?? this.loading,
    );
  }

  @override
  List<Object?> get props => [range, loading, data, activeDays];
}
