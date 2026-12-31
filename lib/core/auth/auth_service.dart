import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';

/// Thin wrapper over Supabase Auth supporting silent anonymous sessions and
/// upgrading/signing in via Email or Google.
@lazySingleton
class AuthService {
  SupabaseClient? get _client =>
      SupabaseConfig.isConfigured ? _tryClient() : null;

  SupabaseClient? _tryClient() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  User? get currentUser => _client?.auth.currentUser;
  Session? get currentSession => _client?.auth.currentSession;

  Stream<AuthState> get onAuthStateChange =>
      _client?.auth.onAuthStateChange ?? const Stream.empty();

  /// Creates an anonymous session in the background if none exists.
  /// Never throws — offline launches must remain unaffected.
  Future<void> ensureAnonymousSession() async {
    final client = _client;
    if (client == null || client.auth.currentSession != null) return;
    try {
      await client.auth.signInAnonymously();
    } catch (_) {
      // Offline or unreachable; user continues seamlessly in local Drift mode.
    }
  }

  /// Links an email + password to the current anonymous user, preserving `uid`.
  Future<UserResponse> linkEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    return client.auth.updateUser(
      UserAttributes(email: email, password: password),
    );
  }

  /// Signs in to an existing email + password account.
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final client = _requireClient();
    return client.auth.signInWithPassword(email: email, password: password);
  }

  /// Links Google OAuth to the current anonymous user, preserving `uid`.
  Future<bool> linkGoogle() async {
    final client = _requireClient();
    return client.auth.linkIdentity(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  /// Signs in with an existing Google account.
  Future<bool> signInWithGoogle() async {
    final client = _requireClient();
    return client.auth.signInWithOAuth(
      OAuthProvider.google,
      redirectTo: SupabaseConfig.redirectUrl,
    );
  }

  Future<void> signOut() async {
    final client = _client;
    if (client == null) return;
    await client.auth.signOut();
  }

  SupabaseClient _requireClient() {
    final client = _client;
    if (client == null) {
      throw StateError('Supabase is not configured or initialized.');
    }
    return client;
  }
}
