/// Compile-time Supabase configuration supplied via `--dart-define` or
/// `--dart-define-from-file`. When omitted, the app runs purely offline.
abstract final class SupabaseConfig {
  static const String url = String.fromEnvironment('SUPABASE_URL');
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  static const String redirectUrl = String.fromEnvironment(
    'SUPABASE_REDIRECT_URL',
    defaultValue: 'io.supabase.aiof://login-callback',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
