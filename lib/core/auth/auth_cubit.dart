import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import 'auth_service.dart';

enum CloudAuthStatus {
  unconfigured,
  offline,
  anonymous,
  authenticated,
}

class CloudAuthState extends Equatable {
  const CloudAuthState({
    required this.status,
    this.userId,
    this.email,
    this.isBusy = false,
    this.error,
  });

  const CloudAuthState.unconfigured()
      : this(status: CloudAuthStatus.unconfigured);

  final CloudAuthStatus status;
  final String? userId;
  final String? email;
  final bool isBusy;
  final String? error;

  bool get isSignedIn =>
      status == CloudAuthStatus.anonymous ||
      status == CloudAuthStatus.authenticated;

  CloudAuthState copyWith({
    CloudAuthStatus? status,
    String? userId,
    String? email,
    bool? isBusy,
    String? error,
    bool clearError = false,
  }) {
    return CloudAuthState(
      status: status ?? this.status,
      userId: userId ?? this.userId,
      email: email ?? this.email,
      isBusy: isBusy ?? this.isBusy,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [status, userId, email, isBusy, error];
}

@lazySingleton
class AuthCubit extends Cubit<CloudAuthState> {
  AuthCubit(this._auth) : super(const CloudAuthState.unconfigured());

  final AuthService _auth;
  StreamSubscription<AuthState>? _sub;

  /// Called non-blocking after `Supabase.initialize` so startup has zero delay.
  Future<void> init() async {
    if (!SupabaseConfig.isConfigured) {
      emit(const CloudAuthState.unconfigured());
      return;
    }

    _sub?.cancel();
    _sub = _auth.onAuthStateChange.listen((_) => _syncFromClient());

    await _auth.ensureAnonymousSession();
    _syncFromClient();
  }

  void _syncFromClient() {
    if (!SupabaseConfig.isConfigured) {
      emit(const CloudAuthState.unconfigured());
      return;
    }
    final user = _auth.currentUser;
    if (user == null) {
      emit(const CloudAuthState(status: CloudAuthStatus.offline));
      return;
    }
    if (user.isAnonymous) {
      emit(CloudAuthState(
        status: CloudAuthStatus.anonymous,
        userId: user.id,
      ));
      return;
    }
    emit(CloudAuthState(
      status: CloudAuthStatus.authenticated,
      userId: user.id,
      email: user.email,
    ));
  }

  Future<bool> linkEmail(String email, String password) async {
    return _run(() async {
      await _auth.linkEmail(email: email.trim(), password: password);
    });
  }

  Future<bool> signInWithEmail(String email, String password) async {
    return _run(() async {
      await _auth.signInWithEmail(email: email.trim(), password: password);
    });
  }

  Future<bool> linkGoogle() async {
    return _run(() => _auth.linkGoogle());
  }

  Future<bool> signInWithGoogle() async {
    return _run(() => _auth.signInWithGoogle());
  }

  Future<void> signOut() async {
    await _run(() => _auth.signOut());
  }

  void clearError() {
    if (state.error != null) {
      emit(state.copyWith(clearError: true));
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    emit(state.copyWith(isBusy: true, clearError: true));
    try {
      await action();
      _syncFromClient();
      return true;
    } on AuthException catch (e) {
      emit(state.copyWith(isBusy: false, error: e.message));
      return false;
    } catch (e) {
      emit(state.copyWith(isBusy: false, error: e.toString()));
      return false;
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
