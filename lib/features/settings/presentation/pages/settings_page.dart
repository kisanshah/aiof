import 'package:auto_route/auto_route.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/auth/auth_cubit.dart';
import '../../../../core/database/seed/dev_seeder.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/sync/sync_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../widgets/profile_sheet.dart';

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
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen,
              AppSpacing.sm,
              AppSpacing.screen,
              AppSpacing.xxl,
            ),
            physics: const BouncingScrollPhysics(),
            children: [
              _ProfileCard(settings: settings),
              const SizedBox(height: AppSpacing.xl),
              const _AccountBackupGroup(),
              const SizedBox(height: AppSpacing.xl),
              _AppearanceGroup(settings: settings),
              const SizedBox(height: AppSpacing.xl),
              _WorkoutGroup(settings: settings),
              if (!kIsWeb) ...[
                const SizedBox(height: AppSpacing.xl),
                _NotificationGroup(settings: settings),
              ],
              const SizedBox(height: AppSpacing.xl),
              const _DataGroup(),
              const SizedBox(height: AppSpacing.xl),
              const _AboutGroup(),
              // Shown in release builds too: testers need a way to populate
              // routines and history, otherwise Progress and History open empty.
              const SizedBox(height: AppSpacing.xl),
              const _DeveloperGroup(),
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
          subtitle: 'Routine reminders',
          icon: HugeIcons.strokeRoundedNotification01,
          value: settings.notificationsEnabled,
          onChanged: cubit.setNotificationsEnabled,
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

/// Debug-only tools (gated by kDebugMode at the call site). Populates sample
/// routines, completed sessions and custom exercises so screens like Progress
/// and History have data to show while testing.
class _DeveloperGroup extends StatefulWidget {
  const _DeveloperGroup();

  @override
  State<_DeveloperGroup> createState() => _DeveloperGroupState();
}

class _DeveloperGroupState extends State<_DeveloperGroup> {
  bool _busy = false;

  Future<void> _loadSampleData() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final seeder = DevSeeder(getIt(), getIt(), getIt());
      await seeder.populate();
      if (mounted) AppSnack.success(context, 'Sample data loaded');
    } catch (e) {
      if (mounted) AppSnack.error(context, 'Seeding failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppTileGroup(
      header: 'Developer',
      children: [
        AppListTile(
          title: 'Load sample data',
          subtitle: 'Routines, completed sessions and custom exercises',
          icon: HugeIcons.strokeRoundedDatabase01,
          showChevron: false,
          trailing: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: _busy ? null : _loadSampleData,
        ),
      ],
    );
  }
}

class _AccountBackupGroup extends StatelessWidget {
  const _AccountBackupGroup();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, CloudAuthState>(
      listener: (context, auth) {
        if (auth.error != null) {
          AppSnack.error(context, auth.error!);
          context.read<AuthCubit>().clearError();
        }
      },
      builder: (context, auth) {
        return BlocBuilder<SyncCubit, SyncState>(
          builder: (context, sync) {
            final statusText = switch (auth.status) {
              CloudAuthStatus.unconfigured => 'Local only (cloud not configured)',
              CloudAuthStatus.offline => 'Offline — changes queued locally',
              CloudAuthStatus.anonymous => 'Guest backup active',
              CloudAuthStatus.authenticated =>
                'Signed in${auth.email != null ? ' as ${auth.email}' : ''}',
            };

            final syncSubtitle = switch (sync.phase) {
              SyncPhase.syncing => 'Syncing…',
              SyncPhase.error => 'Sync error: ${sync.error ?? ''}',
              SyncPhase.idle => sync.lastSyncedAt != null
                  ? 'Last synced ${_formatTime(sync.lastSyncedAt!)}'
                  : 'Tap to sync with cloud',
            };

            return AppTileGroup(
              header: 'Account & Cloud Backup',
              children: [
                AppListTile(
                  title: 'Cloud Status',
                  subtitle: statusText,
                  icon: HugeIcons.strokeRoundedCloud,
                  showChevron: false,
                ),
                if (auth.status != CloudAuthStatus.unconfigured) ...[
                  if (auth.status != CloudAuthStatus.authenticated) ...[
                    AppListTile(
                      title: 'Continue with Google',
                      subtitle: 'Back up and sync across devices',
                      icon: HugeIcons.strokeRoundedGoogle,
                      onTap: auth.isBusy
                          ? null
                          : () => _handleGoogle(context, auth),
                    ),
                    AppListTile(
                      title: 'Sign in or Link Email',
                      subtitle: 'Save progress with email and password',
                      icon: HugeIcons.strokeRoundedMail01,
                      onTap: auth.isBusy
                          ? null
                          : () => _showEmailSheet(context, auth),
                    ),
                  ],
                  AppListTile(
                    title: 'Sync Now',
                    subtitle: syncSubtitle,
                    icon: HugeIcons.strokeRoundedRefresh,
                    showChevron: false,
                    trailing: sync.phase == SyncPhase.syncing
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : null,
                    onTap: sync.phase == SyncPhase.syncing
                        ? null
                        : () => context.read<SyncCubit>().syncNow(),
                  ),
                  if (auth.status == CloudAuthStatus.authenticated)
                    AppListTile(
                      title: 'Sign Out',
                      subtitle: 'Syncs pending changes and clears local data',
                      icon: HugeIcons.strokeRoundedLogout01,
                      showChevron: false,
                      onTap: auth.isBusy ? null : () => _confirmSignOut(context),
                    ),
                ],
              ],
            );
          },
        );
      },
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _handleGoogle(
    BuildContext context,
    CloudAuthState auth,
  ) async {
    final cubit = context.read<AuthCubit>();
    if (auth.status == CloudAuthStatus.anonymous) {
      await cubit.linkGoogle();
    } else {
      await cubit.signInWithGoogle();
    }
  }

  Future<void> _showEmailSheet(
    BuildContext context,
    CloudAuthState auth,
  ) async {
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    var isExisting = auth.status != CloudAuthStatus.anonymous;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(isExisting ? 'Sign in with Email' : 'Link Email'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextButton(
                onPressed: () => setState(() => isExisting = !isExisting),
                child: Text(
                  isExisting
                      ? 'New account? Link current data instead'
                      : 'Already have an account? Sign in',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(isExisting ? 'Sign In' : 'Link'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final cubit = context.read<AuthCubit>();
    final syncCubit = context.read<SyncCubit>();
    final ok = isExisting
        ? await cubit.signInWithEmail(emailCtrl.text, passCtrl.text)
        : await cubit.linkEmail(emailCtrl.text, passCtrl.text);

    if (ok && context.mounted) {
      if (isExisting) {
        await _promptMergeOrReplace(context, syncCubit);
      } else {
        await syncCubit.syncNow();
      }
    }
  }

  Future<void> _promptMergeOrReplace(
    BuildContext context,
    SyncCubit syncCubit,
  ) async {
    final choice = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Existing Account'),
        content: const Text(
          'Merge local workouts and routines with your cloud account, or replace local data with cloud?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'replace'),
            child: const Text('Replace Local'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, 'merge'),
            child: const Text('Merge'),
          ),
        ],
      ),
    );
    if (choice == 'merge') {
      await syncCubit.mergeAndSync();
    } else if (choice == 'replace') {
      await syncCubit.clearLocalAndResync();
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'Pending changes will sync first, then local user data will be cleared from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final syncCubit = context.read<SyncCubit>();
    final authCubit = context.read<AuthCubit>();
    await syncCubit.syncNow();
    await syncCubit.clearLocalAndResync();
    await authCubit.signOut();
  }
}
