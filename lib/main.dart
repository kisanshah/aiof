import 'package:flutter/material.dart';

import 'core/app.dart';
import 'core/database/seed/database_seeder.dart';
import 'core/di/injection.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  configureDependencies();

  // Seed the catalog and initialise notifications; guarded so a failure in
  // either never blocks the app from launching (offline-first).
  try {
    await getIt<DatabaseSeeder>().ensureSeeded();
  } catch (_) {}
  try {
    await getIt<NotificationService>().init();
  } catch (_) {}

  runApp(const AiofApp());
}
