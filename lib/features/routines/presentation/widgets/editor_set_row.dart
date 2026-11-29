import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/duration_input.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/template_models.dart';

/// One planned-set row in the routine builder: a tappable set-type badge and
/// compact target inputs that adapt to the exercise's [tracking] mode. Owns its
/// own text controllers so typing is never interrupted by parent rebuilds.
///
/// The parent keys this row by set id + tracking, so switching the tracking mode
/// rebuilds it fresh (clearing stale field text).
class EditorSetRow extends StatefulWidget {
  const EditorSetRow({
    super.key,
    required this.position,
    required this.set,
    required this.tracking,
    required this.onTypeTap,
    required this.onReps,
    required this.onWeight,
    required this.onSeconds,
    required this.onDelete,
  });

  final int position;
  final TemplateSetDraft set;
  final TrackingType tracking;
  final VoidCallback onTypeTap;
  final ValueChanged<int?> onReps;
  final ValueChanged<double?> onWeight;
  final ValueChanged<int?> onSeconds;
  final VoidCallback onDelete;

  @override
  State<EditorSetRow> createState() => _EditorSetRowState();
}

class _EditorSetRowState extends State<EditorSetRow> {
  /// Targets persist in kilograms; the field shows and accepts the active unit.
  UnitSystem get _units => context.read<SettingsCubit>().state.unitSystem;

  late final TextEditingController _weight = TextEditingController();
  late final TextEditingController _reps =
      TextEditingController(text: widget.set.targetReps?.toString() ?? '');
  late final TextEditingController _seconds = TextEditingController(
    text: widget.set.targetSeconds == null
        ? ''
        : formatMmSs(widget.set.targetSeconds!),
  );

  @override
  void initState() {
    super.initState();
    final kg = widget.set.targetWeight;
    _weight.text = kg == null ? '' : Formatters.weightIn(_units, kg, decimals: 2);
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
    final c = context.colors;
    final type = widget.set.setType;
    final isWorking = type.badge == null;
    final tracking = widget.tracking;

    final fields = <Widget>[
      if (tracking.hasWeight)
        Expanded(
          child: _NumField(
            controller: _weight,
            decimal: true,
            onChanged: (v) {
              final typed = double.tryParse(v);
              widget.onWeight(
                typed == null ? null : _units.toStorageWeight(typed),
              );
            },
          ),
        ),
      if (tracking.hasReps)
        Expanded(
          child: _NumField(
            controller: _reps,
            decimal: false,
            onChanged: (v) => widget.onReps(int.tryParse(v)),
          ),
        ),
      if (tracking.isTimed)
        Expanded(
          child: _NumField(
            controller: _seconds,
            decimal: false,
            hint: '00:00',
            formatters: const [MmSsInputFormatter()],
            onChanged: (v) => widget.onSeconds(parseMmSs(v)),
          ),
        ),
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          GestureDetector(
            onTap: widget.onTypeTap,
            child: Container(
              width: 40,
              height: 40,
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
            fields[i],
          ],
          IconButton(
            onPressed: widget.onDelete,
            icon: Icon(HugeIcons.strokeRoundedDelete02, size: 18, color: c.textTertiary),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }
}

class _NumField extends StatelessWidget {
  const _NumField({
    required this.controller,
    required this.onChanged,
    required this.decimal,
    this.hint = '—',
    this.formatters,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool decimal;
  final String hint;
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
        hintText: hint,
        hintStyle: context.text.numericMd.copyWith(color: c.textTertiary),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 11),
        filled: true,
        fillColor: c.surfaceSunken,
        border: OutlineInputBorder(
          borderRadius: AppRadii.rSm,
          borderSide: BorderSide(color: c.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadii.rSm,
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadii.rSm,
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
      ),
    );
  }
}
