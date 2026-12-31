import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/app.dart';
import 'core/auth/auth_cubit.dart';
import 'core/config/supabase_config.dart';
import 'core/database/seed/database_seeder.dart';
import 'core/di/injection.dart';
import 'core/services/notification_service.dart';
import 'core/settings/settings.dart';
import 'core/sync/sync_cubit.dart';
import 'features/workout/presentation/cubit/active_workout_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();

  // Seed the catalog and initialise notifications; guarded so a failure in
  // either never blocks the app from launching (offline-first).
  try {
    await getIt<DatabaseSeeder>().ensureSeeded();
  } catch (_) {}
  // Preferences must be resolved before the first frame so the app never
  // flashes the wrong theme.
  try {
    await getIt<SettingsCubit>().load();
  } catch (_) {}
  try {
    await getIt<NotificationService>().init();
  } catch (_) {}
  // Restore any in-progress session (and run stale-workout recovery).
  try {
    await getIt<ActiveWorkoutCubit>().restore();
  } catch (_) {}

  runApp(const AiofApp());

  // Cloud auth & sync run strictly non-blocking so landing on home has 0 delay.
  if (SupabaseConfig.isConfigured) {
    unawaited(_initCloud());
  }
}

Future<void> _initCloud() async {
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.anonKey,
    );
    await getIt<AuthCubit>().init();
    await getIt<SyncCubit>().syncNow();
  } catch (_) {
    // Offline or unreachable — app continues locally.
  }
}
