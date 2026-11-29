import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:intl/intl.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings_cubit.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/body_models.dart';
import '../cubit/body_cubit.dart';

/// Opens the log/edit sheet for [type]. Passing [existing] turns it into an
/// edit — though saving any entry onto a day that already has one edits it too,
/// so the two paths converge in the repository.
Future<void> showLogMeasurementSheet(
  BuildContext context, {
  required MeasurementType type,
  MeasurementPoint? existing,
}) {
  final cubit = context.read<BodyCubit>();
  return showAppBottomSheet<void>(
    context,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _LogMeasurementSheet(type: type, existing: existing),
    ),
  );
}

class _LogMeasurementSheet extends StatefulWidget {
  const _LogMeasurementSheet({required this.type, this.existing});

  final MeasurementType type;
  final MeasurementPoint? existing;

  @override
  State<_LogMeasurementSheet> createState() => _LogMeasurementSheetState();
}

class _LogMeasurementSheetState extends State<_LogMeasurementSheet> {
  late final TextEditingController _value;
  late final TextEditingController _note;
  late DateTime _day;

  @override
  void initState() {
    super.initState();
    final units = context.settingsOnce.unitSystem;
    final existing = widget.existing;
    _value = TextEditingController(
      text: existing == null
          ? ''
          : Formatters.decimal(
              widget.type.toDisplay(units, existing.valueMetric),
            ),
    );
    _note = TextEditingController(text: existing?.note ?? '');
    final now = DateTime.now();
    _day = existing?.day ?? DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _value.dispose();
    _note.dispose();
    super.dispose();
  }

  double? get _entered {
    final raw = _value.text.trim().replaceAll(',', '.');
    final parsed = double.tryParse(raw);
    return parsed == null || parsed <= 0 ? null : parsed;
  }

  Future<void> _pickDay() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(now.year - 10),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (picked == null || !mounted) return;
    setState(() => _day = DateTime(picked.year, picked.month, picked.day));
  }

  Future<void> _save() async {
    final entered = _entered;
    if (entered == null) return;
    final units = context.settingsOnce.unitSystem;
    final cubit = context.read<BodyCubit>();
    final navigator = Navigator.of(context);
    final note = _note.text.trim();

    HapticFeedback.selectionClick();
    await cubit.log(
      type: widget.type,
      valueMetric: widget.type.toMetric(units, entered),
      day: _day,
      note: note.isEmpty ? null : note,
    );
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final units = context.units;
    final label = widget.type.label.toLowerCase();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SheetHandle(),
              SheetHeader(
                title: widget.existing == null ? 'Log $label' : 'Edit $label',
                subtitle: 'One entry per day',
                onClose: () => Navigator.of(context).pop(),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  AppSpacing.xl,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _value,
                      autofocus: widget.existing == null,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      textCapitalization: TextCapitalization.none,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Measurement',
                        hintText: '0',
                        suffixIcon: Padding(
                          padding: const EdgeInsets.only(right: AppSpacing.md),
                          child: Text(
                            widget.type.unitSuffix(units),
                            style: context.text.semibold13
                                .copyWith(color: c.textTertiary),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Date',
                      style:
                          context.text.semibold13.copyWith(color: c.textSecondary),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _DayPickerRow(day: _day, onTap: _pickDay),
                    const SizedBox(height: AppSpacing.lg),
                    TextField(
                      controller: _note,
                      maxLines: 2,
                      minLines: 1,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                        hintText: 'e.g. morning, fasted',
                        prefixIcon: Icon(HugeIcons.strokeRoundedNote),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _entered == null ? null : _save,
                        icon: const Icon(HugeIcons.strokeRoundedTick02),
                        label: const Text('Save'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mirrors the input-field chrome so the date reads as another form row.
class _DayPickerRow extends StatelessWidget {
  const _DayPickerRow({required this.day, required this.onTap});

  final DateTime day;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    final isToday = day.year == now.year &&
        day.month == now.month &&
        day.day == now.day;

    return Material(
      color: c.surfaceSunken,
      borderRadius: AppRadii.rMd,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rMd,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadii.rMd,
            border: Border.all(color: c.border),
          ),
          child: Row(
            children: [
              Icon(
                HugeIcons.strokeRoundedCalendar03,
                size: 20,
                color: c.textTertiary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  DateFormat.yMMMEd().format(day),
                  style: context.text.regular16.copyWith(color: c.textPrimary),
                ),
              ),
              if (isToday)
                InfoPill(
                  label: 'Today',
                  color: c.onPrimarySoft,
                  background: c.primarySoft,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
