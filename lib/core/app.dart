import 'package:flutter/material.dart';

import 'router/app_router.dart';
import 'theme/theme.dart';

/// Root application widget. Wires the auto_route config and the light/dark
/// themes (follows the system brightness for full parity).
class AiofApp extends StatefulWidget {
  const AiofApp({super.key});

  @override
  State<AiofApp> createState() => _AiofAppState();
}

class _AiofAppState extends State<AiofApp> {
  final AppRouter _router = AppRouter();

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'aiof',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: _router.config(),
    );
  }
}
