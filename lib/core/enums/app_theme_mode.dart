/// Persisted theme preference. Kept separate from Flutter's [ThemeMode] so the
/// database layer stays free of any `material` import.
enum AppThemeMode {
  system,
  light,
  dark;

  String get label => switch (this) {
        AppThemeMode.system => 'System',
        AppThemeMode.light => 'Light',
        AppThemeMode.dark => 'Dark',
      };
}
