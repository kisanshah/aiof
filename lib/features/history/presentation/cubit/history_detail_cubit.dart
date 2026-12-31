import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/failures.dart';
import '../../data/history_repository.dart';
import '../../domain/history_models.dart';

/// Loads a single finished session's full replay for the detail page.
@injectable
class HistoryDetailCubit extends Cubit<HistoryDetailState> {
  HistoryDetailCubit(this._repository) : super(const HistoryDetailState());

  final HistoryRepository _repository;

  Future<void> load(String sessionId) async {
    emit(const HistoryDetailState(isLoading: true));
    try {
      final detail = await _repository.loadDetail(sessionId);
      if (!isClosed) {
        emit(HistoryDetailState(
          detail: detail,
          isLoading: false,
          failure: detail == null ? const NotFoundFailure('Workout not found') : null,
        ));
      }
    } catch (e) {
      if (!isClosed) {
        emit(HistoryDetailState(
          isLoading: false,
          failure: Failure.from(e),
        ));
      }
    }
  }
}

class HistoryDetailState extends Equatable {
  const HistoryDetailState({
    this.detail,
    this.isLoading = true,
    this.failure,
  });

  final WorkoutHistoryDetail? detail;
  final bool isLoading;
  final Failure? failure;

  @override
  List<Object?> get props => [detail, isLoading, failure];
}
