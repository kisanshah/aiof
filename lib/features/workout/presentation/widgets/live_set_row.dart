import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/duration_input.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/active_models.dart';
import '../cubit/active_workout_cubit.dart';

/// One live set row: tappable set-type badge, ghost-text target inputs that
/// adapt to the exercise's [tracking] mode, and a one-tap completion checkbox.
/// Owns its controllers; the target values show as placeholder ghost text until
/// the set is completed or typed. The current (next-up) set is highlighted.
class LiveSetRow extends StatefulWidget {
  const LiveSetRow({
    super.key,
    required this.position,
    required this.set,
    required this.tracking,
    required this.isCurrent,
    required this.onTypeTap,
    required this.onToggleComplete,
    required this.onWeight,
    required this.onReps,
    required this.onSeconds,
    required this.onDelete,
    required this.setTimer,
    required this.onStartTimer,
    required this.onStopTimer,
  });

  final int position;
  final ActiveSet set;
  final TrackingType tracking;
  final bool isCurrent;
  final VoidCallback onTypeTap;
  final VoidCallback onToggleComplete;
  final ValueChanged<double?> onWeight;
  final ValueChanged<int?> onReps;
  final ValueChanged<int?> onSeconds;
  final VoidCallback onDelete;

  /// The session's in-progress hold (null when nothing is running). Only timed
  /// rows subscribe, so a weighted set never rebuilds on the timer's tick.
  final ValueListenable<SetTimerState?> setTimer;
  final VoidCallback onStartTimer;
  final VoidCallback onStopTimer;

  @override
  State<LiveSetRow> createState() => _LiveSetRowState();
}

class _LiveSetRowState extends State<LiveSetRow> {
  /// Weights persist in kilograms, so the field shows the value converted into
  /// the active unit and converts back on every keystroke.
  UnitSystem get _units => context.read<SettingsCubit>().state.unitSystem;

  String _display(double? kg) =>
      kg == null ? '' : Formatters.weightIn(_units, kg, decimals: 2);

  late final TextEditingController _weight = TextEditingController();
  late final TextEditingController _reps =
      TextEditingController(text: widget.set.actualReps?.toString() ?? '');
  late final TextEditingController _seconds = TextEditingController(
    text: widget.set.actualSeconds == null
        ? ''
        : formatMmSs(widget.set.actualSeconds!),
  );
  late bool _wasCompleted = widget.set.isCompleted;

  /// The sets are mutable models, so `oldWidget` can't reveal a change — this
  /// mirrors the last value the field was synced to.
  late int? _lastSeconds = widget.set.actualSeconds;

  @override
  void initState() {
    super.initState();
    _weight.text = _display(widget.set.actualWeight);
  }

  @override
  void didUpdateWidget(covariant LiveSetRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    // On the commit transition, reflect the ghost-committed values so the row
    // shows the numbers that were logged.
    if (widget.set.isCompleted && !_wasCompleted) {
      if (_weight.text.isEmpty && widget.set.actualWeight != null) {
        _weight.text = _display(widget.set.actualWeight);
      }
      if (_reps.text.isEmpty && widget.set.actualReps != null) {
        _reps.text = widget.set.actualReps.toString();
      }
      if (_seconds.text.isEmpty && widget.set.actualSeconds != null) {
        _seconds.text = formatMmSs(widget.set.actualSeconds!);
      }
    }
    _wasCompleted = widget.set.isCompleted;

    // A finished hold writes its result straight into the model, so pull it
    // into the field — otherwise the row would still read empty.
    final seconds = widget.set.actualSeconds;
    if (seconds != _lastSeconds) {
      _lastSeconds = seconds;
      if (seconds != null) _seconds.text = formatMmSs(seconds);
    }
  }

  @override
  void dispose() {
    _weight.dispose();
    _reps.dispose();
    _seconds.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Only a timed row cares about the ticking hold; subscribing the others
    // would rebuild every weighted set five times a second for nothing.
    if (!widget.tracking.isTimed) return _row(context, null);
    return ValueListenableBuilder<SetTimerState?>(
      valueListenable: widget.setTimer,
      builder: (context, timer, _) =>
          _row(context, timer?.setId == widget.set.id ? timer : null),
    );
  }

  Widget _row(BuildContext context, SetTimerState? running) {
    final c = context.colors;
    final set = widget.set;
    final done = set.isCompleted;
    final type = set.setType;
    final isWorking = type.badge == null;
    final tracking = widget.tracking;

    final fields = <Widget>[
      if (tracking.hasWeight)
        _GhostField(
          controller: _weight,
          ghost: _display(set.targetWeight),
          decimal: true,
          done: done,
          onChanged: (v) {
            final typed = double.tryParse(v);
            widget.onWeight(typed == null ? null : _units.toStorageWeight(typed));
            // Re-evaluate the complete button's enabled state as input changes
            // (the cubit intentionally doesn't rebuild the list on each keystroke).
            setState(() {});
          },
        ),
      if (tracking.hasReps)
        _GhostField(
          controller: _reps,
          ghost: set.targetReps?.toString() ?? '',
          decimal: false,
          done: done,
          onChanged: (v) {
            widget.onReps(int.tryParse(v));
            setState(() {});
          },
        ),
      if (tracking.isTimed)
        if (running != null)
          _RunningHold(state: running)
        else
          _GhostField(
            controller: _seconds,
            ghost:
                set.targetSeconds == null ? '' : formatMmSs(set.targetSeconds!),
            decimal: false,
            done: done,
            formatters: const [MmSsInputFormatter()],
            onChanged: (v) {
              widget.onSeconds(parseMmSs(v));
              setState(() {});
            },
          ),
    ];

    final Color bg;
    final Border? border;
    if (done) {
      bg = c.success.withValues(alpha: 0.10);
      border = null;
    } else if (widget.isCurrent) {
      bg = c.primary.withValues(alpha: 0.06);
      border = Border.all(color: c.primary.withValues(alpha: 0.5));
    } else {
      bg = Colors.transparent;
      border = null;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        border: border,
        borderRadius: AppRadii.rMd,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: widget.onTypeTap,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isWorking
                    ? c.surfaceSunken
                    : type.color(c).withValues(alpha: 0.16),
                borderRadius: AppRadii.rSm,
              ),
              alignment: Alignment.center,
              child: Text(
                type.badge ?? '${widget.position}',
                style: context.text.numericMd.copyWith(
                  color: isWorking ? c.textSecondary : type.color(c),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          for (var i = 0; i < fields.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.sm),
            Expanded(child: fields[i]),
          ],
          // Times the hold in-app, so a plank doesn't mean reaching for a
          // stopwatch on another device.
          if (tracking.isTimed && !done) ...[
            const SizedBox(width: AppSpacing.sm),
            _TimerButton(
              running: running != null,
              onTap: running != null
                  ? widget.onStopTimer
                  : widget.onStartTimer,
            ),
          ],
          const SizedBox(width: AppSpacing.sm),
          _CompleteButton(
            done: done,
            // Empty sets can't be completed — the plan or a typed value is
            // required first.
            enabled: done || set.isLoggable(tracking),
            onTap: widget.onToggleComplete,
            onLongPress: widget.onDelete,
          ),
        ],
      ),
    );
  }
}

/// Takes the input field's place while a hold is being timed: counts down to a
/// planned duration, then — once the plan is beaten — turns green and shows the
/// running total, since holding longer is the point and that total is what gets
/// recorded. A set with no planned duration just counts up.
class _RunningHold extends StatelessWidget {
  const _RunningHold({required this.state});

  final SetTimerState state;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final met = state.reachedTarget;
    final tint = met ? c.success : c.primary;
    final shown = state.isCountdown ? state.remaining : state.elapsed;

    return Container(
      height: 44,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.10),
        borderRadius: AppRadii.rSm,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (state.target != null)
            Align(
              alignment: Alignment.bottomLeft,
              child: FractionallySizedBox(
                widthFactor: state.progress,
                child: Container(height: 3, color: tint),
              ),
            ),
          Center(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  formatMmSs(shown),
                  style: context.text.numericMd.copyWith(
                    color: tint,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (met && state.overtime > 0) ...[
                  const SizedBox(width: 4),
                  Text(
                    '+${formatMmSs(state.overtime)}',
                    style: context.text.medium10.copyWith(color: tint),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Start/stop control for a timed set.
class _TimerButton extends StatelessWidget {
  const _TimerButton({required this.running, required this.onTap});

  final bool running;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: running ? c.primary : c.surfaceSunken,
          borderRadius: AppRadii.rSm,
          border: Border.all(color: running ? c.primary : c.borderStrong),
        ),
        child: Icon(
          running
              ? HugeIcons.strokeRoundedStop
              : HugeIcons.strokeRoundedPlay,
          size: 18,
          color: running ? c.onPrimary : c.textSecondary,
        ),
      ),
    );
  }
}

class _GhostField extends StatelessWidget {
  const _GhostField({
    required this.controller,
    required this.ghost,
    required this.decimal,
    required this.done,
    required this.onChanged,
    this.formatters,
  });

  final TextEditingController controller;
  final String ghost;
  final bool decimal;
  final bool done;
  final ValueChanged<String> onChanged;
  final List<TextInputFormatter>? formatters;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      textAlign: TextAlign.center,
      style: context.text.numericMd.copyWith(color: c.textPrimary),
      inputFormatters: formatters ??
          [
            FilteringTextInputFormatter.allow(
              decimal ? RegExp(r'[0-9.]') : RegExp(r'[0-9]'),
            ),
          ],
      decoration: InputDecoration(
        hintText: ghost.isEmpty ? '—' : ghost,
        hintStyle: context.text.numericMd.copyWith(color: c.textTertiary),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        filled: true,
        fillColor: done ? Colors.transparent : c.surfaceSunken,
        border: OutlineInputBorder(
          borderRadius: AppRadii.rSm,
          borderSide: BorderSide(color: done ? Colors.transparent : c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.rSm,
          borderSide: BorderSide(color: done ? Colors.transparent : c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.rSm,
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
      ),
    );
  }
}

class _CompleteButton extends StatelessWidget {
  const _CompleteButton({
    required this.done,
    required this.enabled,
    required this.onTap,
    required this.onLongPress,
  });

  final bool done;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: done
              ? c.success
              : enabled
                  ? c.surfaceSunken
                  : c.surfaceSunken.withValues(alpha: 0.5),
          borderRadius: AppRadii.rSm,
          border: Border.all(
            color: done
                ? c.success
                : enabled
                    ? c.borderStrong
                    : c.border,
          ),
        ),
        child: Icon(
          HugeIcons.strokeRoundedTick02,
          size: 20,
          color: done
              ? Colors.white
              : enabled
                  ? c.textTertiary
                  : c.textTertiary.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}
