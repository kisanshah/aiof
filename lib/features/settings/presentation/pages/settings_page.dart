import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../widgets/profile_sheet.dart';
import '../widgets/rest_timer_sheet.dart';

/// Every app preference in one place, grouped the way iOS settings are so the
/// destructive actions stay far from the everyday toggles.
@RoutePage()
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: BlocBuilder<SettingsCubit, AppSettings>(
        builder: (context, settings) {
          return ListView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              120 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            physics: const BouncingScrollPhysics(),
            children: [
              _ProfileCard(settings: settings),
              const SizedBox(height: AppSpacing.xl),
              _AppearanceGroup(settings: settings),
              const SizedBox(height: AppSpacing.xl),
              _WorkoutGroup(settings: settings),
              const SizedBox(height: AppSpacing.xl),
              _NotificationGroup(settings: settings),
              const SizedBox(height: AppSpacing.xl),
              _FeaturesGroup(settings: settings),
              const SizedBox(height: AppSpacing.xl),
              const _DataGroup(),
              const SizedBox(height: AppSpacing.xl),
              const _AboutGroup(),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final units = settings.unitSystem;
    final age = settings.ageAt(DateTime.now());

    final details = <String>[
      if (settings.heightCm != null)
        Formatters.lengthWithUnit(units, settings.heightCm),
      if (age != null) '$age yrs',
      if (settings.gender != null) settings.gender!.label,
    ];

    return Material(
      color: c.surface,
      borderRadius: AppRadii.rLg,
      child: InkWell(
        onTap: () => showProfileSheet(context),
        borderRadius: AppRadii.rLg,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rLg,
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: c.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              HugeIcons.strokeRoundedUserCircle,
              size: 28,
              color: c.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  settings.displayName?.isNotEmpty == true
                      ? settings.displayName!
                      : 'Set up your profile',
                  style: context.text.bold18.copyWith(color: c.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  details.isEmpty ? 'Height, age and sex' : details.join(' · '),
                  style: context.text.regular13.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          Icon(
            HugeIcons.strokeRoundedArrowRight01,
            size: 18,
            color: c.textTertiary,
          ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppearanceGroup extends StatelessWidget {
  const _AppearanceGroup({required this.settings});
  final AppSettings settings;

  IconData _themeIcon(AppThemeMode mode) => switch (mode) {
        AppThemeMode.system => HugeIcons.strokeRoundedComputer,
        AppThemeMode.light => HugeIcons.strokeRoundedSun03,
        AppThemeMode.dark => HugeIcons.strokeRoundedMoon02,
      };

  Future<void> _pickTheme(BuildContext context) async {
    final choice = await showAppOptionSheet<AppThemeMode>(
      context,
      title: 'Appearance',
      subtitle: 'System follows your device setting',
      selected: settings.themeMode,
      options: [
        for (final mode in AppThemeMode.values)
          AppOption(value: mode, label: mode.label, icon: _themeIcon(mode)),
      ],
    );
    if (choice != null && context.mounted) {
      await context.read<SettingsCubit>().setThemeMode(choice);
    }
  }

  Future<void> _pickUnits(BuildContext context) async {
    final choice = await showAppOptionSheet<UnitSystem>(
      context,
      title: 'Units',
      subtitle: 'Changes how values are displayed — nothing is re-saved',
      selected: settings.unitSystem,
      options: [
        for (final system in UnitSystem.values)
          AppOption(
            value: system,
            label: system.label,
            description: system.description,
          ),
      ],
    );
    if (choice != null && context.mounted) {
      await context.read<SettingsCubit>().setUnitSystem(choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppTileGroup(
      header: 'Appearance',
      children: [
        AppListTile(
          title: 'Theme',
          subtitle: 'Light, dark or follow the system',
          icon: _themeIcon(settings.themeMode),
          value: settings.themeMode.label,
          onTap: () => _pickTheme(context),
        ),
        AppListTile(
          title: 'Units',
          subtitle: settings.unitSystem.description,
          icon: HugeIcons.strokeRoundedRuler,
          value: settings.unitSystem.label,
          onTap: () => _pickUnits(context),
        ),
      ],
    );
  }
}

class _WorkoutGroup extends StatelessWidget {
  const _WorkoutGroup({required this.settings});
  final AppSettings settings;

  Future<void> _pickWeeklyGoal(BuildContext context) async {
    final choice = await showAppOptionSheet<int>(
      context,
      title: 'Weekly workout goal',
      subtitle: 'Drives the consistency target on Progress',
      selected: settings.weeklyWorkoutGoal,
      options: [
        for (var n = 1; n <= 7; n++)
          AppOption(value: n, label: '$n ${n == 1 ? 'workout' : 'workouts'}'),
      ],
    );
    if (choice != null && context.mounted) {
      await context.read<SettingsCubit>().setWeeklyWorkoutGoal(choice);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return AppTileGroup(
      header: 'Workout',
      children: [
        AppListTile(
          title: 'Default rest timer',
          subtitle: 'Applied to new sets',
          icon: HugeIcons.strokeRoundedTimer02,
          value: Formatters.duration(settings.restDuration),
          onTap: () => showRestTimerSheet(context),
        ),
        AppSwitchTile(
          title: 'Auto-start rest timer',
          subtitle: 'Start counting as soon as a set is logged',
          icon: HugeIcons.strokeRoundedClock01,
          value: settings.autoStartRestTimer,
          onChanged: cubit.setAutoStartRestTimer,
        ),
        AppSwitchTile(
          title: 'Haptic feedback',
          subtitle: 'Vibrate on set completion and timer end',
          icon: HugeIcons.strokeRoundedHoldPhone,
          value: settings.hapticsEnabled,
          onChanged: cubit.setHapticsEnabled,
        ),
        AppListTile(
          title: 'Weekly goal',
          subtitle: 'Workouts per week',
          icon: HugeIcons.strokeRoundedTarget02,
          value: '${settings.weeklyWorkoutGoal}×',
          onTap: () => _pickWeeklyGoal(context),
        ),
      ],
    );
  }
}

class _NotificationGroup extends StatelessWidget {
  const _NotificationGroup({required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return AppTileGroup(
      header: 'Notifications',
      children: [
        AppSwitchTile(
          title: 'Allow notifications',
          subtitle: 'Routine reminders and timer alerts',
          icon: HugeIcons.strokeRoundedNotification01,
          value: settings.notificationsEnabled,
          onChanged: cubit.setNotificationsEnabled,
        ),
        AppSwitchTile(
          title: 'Rest timer alert',
          subtitle: 'Notify when a rest period finishes',
          icon: HugeIcons.strokeRoundedAlarmClock,
          value: settings.restTimerAlertEnabled,
          // Pointless without the master switch, so it follows it.
          enabled: settings.notificationsEnabled,
          onChanged: cubit.setRestTimerAlertEnabled,
        ),
      ],
    );
  }
}

class _FeaturesGroup extends StatelessWidget {
  const _FeaturesGroup({required this.settings});
  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SettingsCubit>();
    return AppTileGroup(
      header: 'Features',
      children: [
        AppSwitchTile(
          title: 'Diet tracker',
          subtitle: 'Track meals, water intake, and nutrition goals',
          icon: HugeIcons.strokeRoundedApple01,
          value: settings.dietEnabled,
          onChanged: cubit.setDietEnabled,
        ),
      ],
    );
  }
}

class _DataGroup extends StatelessWidget {
  const _DataGroup();

  @override
  Widget build(BuildContext context) {
    return AppTileGroup(
      header: 'Your data',
      children: [
        AppListTile(
          title: 'Workout history',
          subtitle: 'Browse every session you have logged',
          icon: HugeIcons.strokeRoundedTime04,
          onTap: () => context.router.push(const HistoryRoute()),
        ),
        AppListTile(
          title: 'Weight',
          subtitle: 'Track your bodyweight over time',
          icon: HugeIcons.strokeRoundedWeightScale01,
          onTap: () => context.router.push(const BodyRoute()),
        ),
      ],
    );
  }
}

class _AboutGroup extends StatelessWidget {
  const _AboutGroup();

  Future<void> _reset(BuildContext context) async {
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Reset preferences?',
      message:
          'Theme, units, timers and notification settings return to their '
          'defaults. Your workouts, routines and measurements are not touched.',
      confirmLabel: 'Reset',
      tone: AppDialogTone.danger,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<SettingsCubit>().resetToDefaults();
    if (context.mounted) {
      AppSnack.success(context, 'Preferences reset to defaults');
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppTileGroup(
      header: 'About',
      children: [
        const AppListTile(
          title: 'Version',
          icon: HugeIcons.strokeRoundedInformationCircle,
          value: '0.1.0',
          showChevron: false,
        ),
        AppListTile(
          title: 'Reset preferences',
          subtitle: 'Restore every setting on this screen',
          icon: HugeIcons.strokeRoundedRefresh,
          destructive: true,
          showChevron: false,
          onTap: () => _reset(context),
        ),
      ],
    );
  }
}
