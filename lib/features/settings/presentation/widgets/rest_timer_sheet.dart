import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// Picks the default rest duration. Offers the common presets plus a fine
/// stepper, because lifters tend to want either "the usual 90s" or an exact
/// number — not a slider in between.
Future<void> showRestTimerSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context,
    builder: (_) => const _RestTimerSheet(),
  );
}

const List<int> _presets = [30, 45, 60, 90, 120, 180, 240, 300];

class _RestTimerSheet extends StatefulWidget {
  const _RestTimerSheet();

  @override
  State<_RestTimerSheet> createState() => _RestTimerSheetState();
}

class _RestTimerSheetState extends State<_RestTimerSheet> {
  late int _seconds = context.read<SettingsCubit>().state.restTimerSeconds;

  void _nudge(int delta) {
    setState(() => _seconds = (_seconds + delta).clamp(15, 600));
  }

  Future<void> _save() async {
    await context.read<SettingsCubit>().setRestTimerSeconds(_seconds);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AppSheet(
      title: 'Default rest timer',
      subtitle: 'New sets start with this rest period',
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: _save, child: const Text('Save')),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              borderRadius: AppRadii.rLg,
              border: Border.all(color: c.border),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.remove_rounded),
                  iconSize: 20,
                  onPressed: () => _nudge(-15),
                  style: IconButton.styleFrom(
                    backgroundColor: c.surface,
                    foregroundColor: c.textSecondary,
                    minimumSize: const Size(40, 40),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadii.rSm,
                    ),
                  ),
                ),
                SizedBox(
                  width: 140,
                  child: Text(
                    Formatters.duration(Duration(seconds: _seconds)),
                    textAlign: TextAlign.center,
                    style: context.text.numericXl.copyWith(
                      color: c.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.add_rounded),
                  iconSize: 20,
                  onPressed: () => _nudge(15),
                  style: IconButton.styleFrom(
                    backgroundColor: c.surface,
                    foregroundColor: c.textSecondary,
                    minimumSize: const Size(40, 40),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadii.rSm,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final preset in _presets)
                ChoiceChip(
                  selected: _seconds == preset,
                  onSelected: (_) => setState(() => _seconds = preset),
                  label: Text(Formatters.duration(Duration(seconds: preset))),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
