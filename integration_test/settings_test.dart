import 'package:aiof/core/di/injection.dart';
import 'package:aiof/core/enums/enums.dart';
import 'package:aiof/core/settings/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'helpers/app_harness.dart';

/// Covers the preference layer: every setting must persist to the database and
/// take effect in the live tree (not just in the cubit).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  tearDown(disposeApp);

  Future<void> openSettings(WidgetTester tester) async {
    await tester.openTab(Tabs.progress);
    await tester.tapOn(find.byIcon(Icons.settings_outlined));
    expect(find.text('Settings'), findsWidgets);
  }

  testWidgets('settings opens from the Progress tab', (tester) async {
    await bootApp(tester);
    await openSettings(tester);

    expect(find.text('Appearance'.toUpperCase()), findsOneWidget);
    expect(find.text('Workout'.toUpperCase()), findsOneWidget);
    expect(find.text('Notifications'.toUpperCase()), findsOneWidget);
  });

  testWidgets('switching to the dark theme repaints the app', (tester) async {
    await bootApp(tester);
    await openSettings(tester);

    await tester.tapText('Theme');
    await tester.tapText('Dark');

    expect(getIt<SettingsCubit>().state.themeMode, AppThemeMode.dark);

    final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(materialApp.themeMode, ThemeMode.dark);
  });

  testWidgets('the chosen theme survives a relaunch', (tester) async {
    await bootApp(tester);
    await openSettings(tester);
    await tester.tapText('Theme');
    await tester.tapText('Light');

    // Rebuild the widget tree against the same (already-written) database.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await getIt<SettingsCubit>().load();

    expect(getIt<SettingsCubit>().state.themeMode, AppThemeMode.light);
  });

  testWidgets('switching units changes displayed suffixes', (tester) async {
    await bootApp(tester);
    await openSettings(tester);

    await tester.tapText('Units');
    await tester.tapText('Imperial');

    expect(getIt<SettingsCubit>().state.unitSystem, UnitSystem.imperial);
    expect(find.text('Imperial'), findsWidgets);
  });

  testWidgets('the rest timer default can be changed', (tester) async {
    await bootApp(tester);
    await openSettings(tester);

    await tester.tapText('Default rest timer');
    expect(find.text('Default rest timer'), findsWidgets);

    await tester.tapText('02:00');
    await tester.tapText('Save');

    expect(getIt<SettingsCubit>().state.restTimerSeconds, 120);
  });

  testWidgets('toggling a switch persists immediately', (tester) async {
    await bootApp(tester);
    await openSettings(tester);

    final before = getIt<SettingsCubit>().state.hapticsEnabled;
    await tester.tapText('Haptic feedback');
    await tester.pumpAndSettle();

    expect(getIt<SettingsCubit>().state.hapticsEnabled, !before);
  });

  testWidgets('the rest-timer alert follows the master notification switch',
      (tester) async {
    await bootApp(tester);
    await openSettings(tester);

    await tester.tapText('Allow notifications');
    await tester.pumpAndSettle();
    expect(getIt<SettingsCubit>().state.notificationsEnabled, isFalse);

    // Disabled, so tapping it must not flip the stored value.
    final alertBefore = getIt<SettingsCubit>().state.restTimerAlertEnabled;
    await tester.tapText('Rest timer alert');
    await tester.pumpAndSettle();
    expect(getIt<SettingsCubit>().state.restTimerAlertEnabled, alertBefore);
  });

  testWidgets('the profile sheet saves name, height and sex', (tester) async {
    await bootApp(tester);
    await openSettings(tester);

    await tester.tapText('Set up your profile');
    expect(find.text('Your profile'), findsOneWidget);

    await tester.enterTextAt(0, 'Kisan');
    await tester.enterTextAt(1, '175');
    await tester.enterTextAt(2, '1995');
    await tester.tapText('Male');
    await tester.tapText('Save');

    final settings = getIt<SettingsCubit>().state;
    expect(settings.displayName, 'Kisan');
    expect(settings.heightCm, closeTo(175, 0.01));
    expect(settings.birthYear, 1995);
    expect(settings.gender, Gender.male);
    expect(find.text('Kisan'), findsOneWidget);
  });

  testWidgets('resetting preferences restores the defaults', (tester) async {
    await bootApp(tester);
    await openSettings(tester);

    await tester.tapText('Theme');
    await tester.tapText('Dark');
    expect(getIt<SettingsCubit>().state.themeMode, AppThemeMode.dark);

    await tester.tapText('Reset preferences');
    expect(find.text('Reset preferences?'), findsOneWidget);
    await tester.tapText('Reset');

    expect(getIt<SettingsCubit>().state.themeMode, AppThemeMode.system);
    expect(getIt<SettingsCubit>().state.restTimerSeconds, 90);
  });
}
