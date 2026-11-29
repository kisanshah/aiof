import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// Edits the lightweight profile block. Height is entered in the user's active
/// unit and converted to cm on save, so switching units never rewrites stored
/// values.
Future<void> showProfileSheet(BuildContext context) {
  return showAppBottomSheet<void>(
    context,
    builder: (_) => const _ProfileSheet(),
  );
}

class _ProfileSheet extends StatefulWidget {
  const _ProfileSheet();

  @override
  State<_ProfileSheet> createState() => _ProfileSheetState();
}

class _ProfileSheetState extends State<_ProfileSheet> {
  late final TextEditingController _name;
  late final TextEditingController _height;
  late final TextEditingController _birthYear;
  Gender? _gender;

  @override
  void initState() {
    super.initState();
    final settings = context.read<SettingsCubit>().state;
    final units = settings.unitSystem;
    _name = TextEditingController(text: settings.displayName ?? '');
    _height = TextEditingController(
      text: settings.heightCm == null
          ? ''
          : Formatters.decimal(units.toDisplayLength(settings.heightCm!)),
    );
    _birthYear = TextEditingController(
      text: settings.birthYear?.toString() ?? '',
    );
    _gender = settings.gender;
  }

  @override
  void dispose() {
    _name.dispose();
    _height.dispose();
    _birthYear.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final units = context.read<SettingsCubit>().state.unitSystem;
    final heightInput = double.tryParse(_height.text.trim());
    final year = int.tryParse(_birthYear.text.trim());
    final thisYear = DateTime.now().year;

    await context.read<SettingsCubit>().saveProfile(
          displayName: _name.text.trim().isEmpty ? null : _name.text.trim(),
          heightCm: heightInput == null || heightInput <= 0
              ? null
              : units.toStorageLength(heightInput),
          birthYear: year == null || year < 1900 || year > thisYear ? null : year,
          gender: _gender,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final units = context.units;
    return AppSheet(
      title: 'Your profile',
      subtitle: 'Used to personalise calorie and training targets',
      footer: SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: _save, child: const Text('Save')),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Name',
              hintText: 'Optional',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _height,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                  ],
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Height (${units.lengthUnit})',
                    hintText: units == UnitSystem.metric ? '175' : '69',
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _birthYear,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Birth year',
                    hintText: '1995',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'Sex',
            style:
                context.text.semibold13.copyWith(color: context.colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              for (final gender in Gender.values) ...[
                if (gender != Gender.values.first)
                  const SizedBox(width: AppSpacing.sm),
                ChoiceChip(
                  selected: _gender == gender,
                  onSelected: (_) => setState(
                    () => _gender = _gender == gender ? null : gender,
                  ),
                  label: Text(gender.label),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}
