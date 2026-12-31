import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../data/history_repository.dart';
import '../../domain/history_models.dart';

/// Loads a single finished session's full replay for the detail page.
@injectable
class HistoryDetailCubit extends Cubit<HistoryDetailState> {
  HistoryDetailCubit(this._repository) : super(const HistoryDetailState());

  final HistoryRepository _repository;

  Future<void> load(String sessionId) async {
    emit(const HistoryDetailState(isLoading: true));
    final detail = await _repository.loadDetail(sessionId);
    if (!isClosed) {
      emit(HistoryDetailState(detail: detail, isLoading: false));
    }
  }
}

class HistoryDetailState extends Equatable {
  const HistoryDetailState({
    this.detail,
    this.isLoading = true,
  });

  final WorkoutHistoryDetail? detail;
  final bool isLoading;

  @override
  List<Object?> get props => [detail, isLoading];
}
