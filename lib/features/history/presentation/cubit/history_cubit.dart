import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';

import '../../data/history_repository.dart';
import '../../domain/history_models.dart';

/// Drives the history browser. Deletions re-run the full load because removing
/// a session can hand a personal record back to an older one.
@injectable
class HistoryCubit extends Cubit<HistoryState> {
  HistoryCubit(this._repository) : super(const HistoryState());

  final HistoryRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true));
    final entries = await _repository.loadHistory(filter: state.filter);
    emit(state.copyWith(isLoading: false, entries: entries));
  }

  Future<void> setFilter(HistoryFilter filter) async {
    if (filter == state.filter) return;
    emit(state.copyWith(filter: filter, isLoading: true));
    final entries = await _repository.loadHistory(filter: filter);
    emit(state.copyWith(isLoading: false, entries: entries));
  }

  Future<void> delete(String id) async {
    await _repository.deleteSession(id);
    await load();
  }
}

class HistoryState extends Equatable {
  const HistoryState({
    this.isLoading = true,
    this.entries = const [],
    this.filter = HistoryFilter.all,
  });

  static final DateFormat _monthLabel = DateFormat('MMMM yyyy');

  final bool isLoading;
  final List<WorkoutHistoryEntry> entries;
  final HistoryFilter filter;

  bool get isEmpty => entries.isEmpty;

  /// Entries bucketed under a "MMMM yyyy" heading. [entries] is already newest
  /// first and the map keeps insertion order, so both months and the workouts
  /// inside them stay in that order.
  Map<String, List<WorkoutHistoryEntry>> get grouped {
    final grouped = <String, List<WorkoutHistoryEntry>>{};
    for (final entry in entries) {
      (grouped[_monthLabel.format(entry.startedAt)] ??= []).add(entry);
    }
    return grouped;
  }

  HistoryState copyWith({
    bool? isLoading,
    List<WorkoutHistoryEntry>? entries,
    HistoryFilter? filter,
  }) {
    return HistoryState(
      isLoading: isLoading ?? this.isLoading,
      entries: entries ?? this.entries,
      filter: filter ?? this.filter,
    );
  }

  @override
  List<Object?> get props => [isLoading, entries, filter];
}
