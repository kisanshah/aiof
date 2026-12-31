import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../config/supabase_config.dart';
import 'sync_service.dart';

enum SyncPhase { idle, syncing, error }

class SyncState extends Equatable {
  const SyncState({
    this.phase = SyncPhase.idle,
    this.lastSyncedAt,
    this.error,
  });

  final SyncPhase phase;
  final DateTime? lastSyncedAt;
  final String? error;

  SyncState copyWith({
    SyncPhase? phase,
    DateTime? lastSyncedAt,
    String? error,
    bool clearError = false,
  }) {
    return SyncState(
      phase: phase ?? this.phase,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [phase, lastSyncedAt, error];
}

@lazySingleton
class SyncCubit extends Cubit<SyncState> {
  SyncCubit(this._sync) : super(const SyncState());

  final SyncService _sync;

  Future<void> syncNow() async {
    if (!SupabaseConfig.isConfigured || state.phase == SyncPhase.syncing) {
      return;
    }
    emit(state.copyWith(phase: SyncPhase.syncing, clearError: true));
    try {
      final ran = await _sync.sync();
      emit(state.copyWith(
        phase: SyncPhase.idle,
        lastSyncedAt: ran ? DateTime.now() : state.lastSyncedAt,
      ));
    } catch (e) {
      emit(state.copyWith(phase: SyncPhase.error, error: e.toString()));
    }
  }

  Future<void> clearLocalAndResync() async {
    await _sync.clearLocalUserData();
    await syncNow();
  }

  Future<void> mergeAndSync() async {
    await _sync.requeueAllForMerge();
    await syncNow();
  }
}
