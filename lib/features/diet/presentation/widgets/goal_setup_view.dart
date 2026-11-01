import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/settings/settings.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../body/data/body_repository.dart';
import '../../data/diet_goal_repository.dart';
import '../../domain/services/calorie_calculator.dart';

/// Sets the calorie target: pick a direction, type your stats, see your
/// maintenance figure, then commit to a number of your own.
///
/// Every field is typed in place — an earlier version opened a sheet per value,
/// which meant five taps before anything was even entered. The calculator only
/// ever suggests: someone who knows they grow on 3,000 should not be argued
/// down to 3,100 by an equation with ±200 error bars.
class GoalSetupView extends StatefulWidget {
  const GoalSetupView({super.key, this.existing, this.onSaved});

  final DietGoalEntry? existing;
  final VoidCallback? onSaved;

  @override
  State<GoalSetupView> createState() => _GoalSetupViewState();
}

class _GoalSetupViewState extends State<GoalSetupView> {
  final _repository = getIt<DietGoalRepository>();

  final _weight = TextEditingController();
  final _heightCm = TextEditingController();
  final _heightFt = TextEditingController();
  final _heightIn = TextEditingController();
  final _age = TextEditingController();
  final _target = TextEditingController();

  GoalDirection _direction = GoalDirection.maintain;
  ActivityLevel _activity = ActivityLevel.moderate;
  Gender? _gender;

  /// Per-field units rather than one global switch: plenty of people know
  /// their weight in kilos but their height in feet.
  UnitSystem _weightUnit = UnitSystem.metric;
  bool _heightInFeet = false;

  bool _saving = false;

  /// Set once the target is typed, so changing a stat stops overwriting a
  /// number the user chose on purpose.
  bool _targetEdited = false;

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  @override
  void dispose() {
    for (final controller in [
      _weight,
      _heightCm,
      _heightFt,
      _heightIn,
      _age,
      _target
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Pulls what the app already knows — profile for height/age/sex, the weight
  /// tracker for the latest bodyweight — so this asks for as little as possible.
  Future<void> _prefill() async {
    final existing = widget.existing;
    final settings = context.settingsOnce;
    double? trackedWeight;
    try {
      trackedWeight = await getIt<BodyRepository>().latestBodyweightKg();
    } catch (_) {
      trackedWeight = null;
    }
    if (!mounted) return;

    final weightKg = existing?.weightKg ?? trackedWeight;
    final heightCm = existing?.heightCm ?? settings.heightCm;
    final age = existing?.age ?? settings.ageAt(DateTime.now());

    setState(() {
      _direction = existing?.direction ?? GoalDirection.maintain;
      _activity = existing?.activityLevel ?? ActivityLevel.moderate;
      _gender = existing?.gender ?? settings.gender;
      // Default the toggles to however the rest of the app is set.
      _weightUnit = settings.unitSystem;
      _heightInFeet = settings.unitSystem == UnitSystem.imperial;

      if (weightKg != null) _writeWeight(weightKg);
      if (heightCm != null) _writeHeight(heightCm);
      if (age != null) _age.text = age.toString();
      if (existing != null) {
        _target.text = existing.targetCalories.toString();
        _targetEdited = true;
      }
    });
    _syncSuggestedTarget();
  }

  // ── Field ⇄ metric conversion ───────────────────────────────────────────
  void _writeWeight(double kg) =>
      _weight.text = _trim(_weightUnit.toDisplayWeight(kg));

  double? get _weightKg {
    final typed = double.tryParse(_weight.text.trim());
    if (typed == null || typed <= 0) return null;
    return _weightUnit.toStorageWeight(typed);
  }

  void _writeHeight(double cm) {
    if (_heightInFeet) {
      final totalInches = cm * 0.393700787;
      _heightFt.text = (totalInches / 12).floor().toString();
      _heightIn.text = (totalInches % 12).round().toString();
    } else {
      _heightCm.text = _trim(cm);
    }
  }

  double? get _heightCmValue {
    if (_heightInFeet) {
      final feet = double.tryParse(_heightFt.text.trim()) ?? 0;
      final inches = double.tryParse(_heightIn.text.trim()) ?? 0;
      final total = feet * 12 + inches;
      return total <= 0 ? null : total / 0.393700787;
    }
    final cm = double.tryParse(_heightCm.text.trim());
    return (cm == null || cm <= 0) ? null : cm;
  }

  int? get _ageValue {
    final age = int.tryParse(_age.text.trim());
    return (age == null || age <= 0) ? null : age;
  }

  int? get _targetValue => int.tryParse(_target.text.trim());

  bool get _hasStats =>
      _weightKg != null &&
      _heightCmValue != null &&
      _ageValue != null &&
      _gender != null;

  int? get _maintenance {
    if (!_hasStats) return null;
    return CalorieCalculator.maintenance(
      weightKg: _weightKg!,
      heightCm: _heightCmValue!,
      age: _ageValue!,
      gender: _gender!,
      activity: _activity,
    );
  }

  void _syncSuggestedTarget() {
    final maintenance = _maintenance;
    if (maintenance != null && !_targetEdited) {
      _target.text =
          CalorieCalculator.suggestedTarget(maintenance, _direction).toString();
    }
    setState(() {});
  }

  void _setWeightUnit(UnitSystem unit) {
    if (unit == _weightUnit) return;
    final kg = _weightKg;
    setState(() => _weightUnit = unit);
    if (kg != null) _writeWeight(kg);
    _syncSuggestedTarget();
  }

  void _setHeightInFeet(bool inFeet) {
    if (inFeet == _heightInFeet) return;
    final cm = _heightCmValue;
    setState(() => _heightInFeet = inFeet);
    if (cm != null) _writeHeight(cm);
    _syncSuggestedTarget();
  }

  Future<void> _save() async {
    final maintenance = _maintenance;
    final target = _targetValue;
    if (maintenance == null || target == null || target < 800) return;

    setState(() => _saving = true);
    try {
      await _repository.save(
        direction: _direction,
        maintenanceCalories: maintenance,
        targetCalories: target,
        activity: _activity,
        weightKg: _weightKg!,
        heightCm: _heightCmValue!,
        age: _ageValue!,
        gender: _gender!,
      );
      if (mounted) widget.onSaved?.call();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _trim(double value) =>
      value == value.roundToDouble() ? value.round().toString() : value.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final maintenance = _maintenance;
    final target = _targetValue;
    final weightKg = _weightKg;
    final split = (target != null && weightKg != null)
        ? CalorieCalculator.macros(targetCalories: target, weightKg: weightKg)
        : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xxl),
      physics: const BouncingScrollPhysics(),
      children: [
        const SectionHeader(
          title: 'What are you aiming for?',
          subtitle: 'This only sets your starting number',
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            for (final direction in GoalDirection.values) ...[
              if (direction != GoalDirection.values.first)
                const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _DirectionTile(
                  direction: direction,
                  selected: _direction == direction,
                  onTap: () {
                    setState(() => _direction = direction);
                    _syncSuggestedTarget();
                  },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionHeader(title: 'Your numbers'),
        const SizedBox(height: AppSpacing.md),

        _FieldLabel(
          label: 'Weight',
          trailing: _UnitToggle(
            options: const ['kg', 'lb'],
            selectedIndex: _weightUnit == UnitSystem.metric ? 0 : 1,
            onChanged: (i) => _setWeightUnit(
                i == 0 ? UnitSystem.metric : UnitSystem.imperial),
          ),
        ),
        TextField(
          controller: _weight,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
          ],
          decoration: InputDecoration(suffixText: _weightUnit.weightUnit),
          onChanged: (_) => _syncSuggestedTarget(),
        ),
        const SizedBox(height: AppSpacing.lg),

        _FieldLabel(
          label: 'Height',
          trailing: _UnitToggle(
            options: const ['cm', 'ft'],
            selectedIndex: _heightInFeet ? 1 : 0,
            onChanged: (i) => _setHeightInFeet(i == 1),
          ),
        ),
        if (_heightInFeet)
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _heightFt,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(suffixText: 'ft'),
                  onChanged: (_) => _syncSuggestedTarget(),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextField(
                  controller: _heightIn,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(suffixText: 'in'),
                  onChanged: (_) => _syncSuggestedTarget(),
                ),
              ),
            ],
          )
        else
          TextField(
            controller: _heightCm,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
            ],
            decoration: const InputDecoration(suffixText: 'cm'),
            onChanged: (_) => _syncSuggestedTarget(),
          ),
        const SizedBox(height: AppSpacing.lg),

        const _FieldLabel(label: 'Age'),
        TextField(
          controller: _age,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(suffixText: 'years'),
          onChanged: (_) => _syncSuggestedTarget(),
        ),
        const SizedBox(height: AppSpacing.lg),

        const _FieldLabel(label: 'Sex'),
        Row(
          children: [
            for (final gender in Gender.values) ...[
              if (gender != Gender.values.first)
                const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ChoicePill(
                  label: gender.label,
                  selected: _gender == gender,
                  onTap: () {
                    setState(() => _gender = gender);
                    _syncSuggestedTarget();
                  },
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        const _FieldLabel(label: 'Activity'),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final level in ActivityLevel.values)
              _ChoicePill(
                label: level.label,
                selected: _activity == level,
                onTap: () {
                  setState(() => _activity = level);
                  _syncSuggestedTarget();
                },
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),

        if (maintenance != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              borderRadius: AppRadii.rLg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('YOUR MAINTENANCE',
                    style:
                        context.text.overline.copyWith(color: c.textTertiary)),
                const SizedBox(height: 4),
                Text('$maintenance kcal',
                    style:
                        context.text.numericXl.copyWith(color: c.textPrimary)),
                const SizedBox(height: 4),
                Text('What you burn on an average day',
                    style: context.text.regular13
                        .copyWith(color: c.textSecondary)),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const SectionHeader(
            title: 'Your daily target',
            subtitle: 'Change it to whatever you actually want to eat',
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _target,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: context.text.numericLg.copyWith(color: c.textPrimary),
            decoration: const InputDecoration(suffixText: 'kcal'),
            onChanged: (_) => setState(() => _targetEdited = true),
          ),
          if (target != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(_offsetLabel(maintenance, target),
                style:
                    context.text.regular13.copyWith(color: c.textSecondary)),
          ],
          if (split != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                _MacroChip(
                    label: 'Protein', grams: split.protein, color: c.protein),
                const SizedBox(width: AppSpacing.sm),
                _MacroChip(label: 'Carbs', grams: split.carbs, color: c.carbs),
                const SizedBox(width: AppSpacing.sm),
                _MacroChip(label: 'Fat', grams: split.fat, color: c.fat),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed:
                  _saving || target == null || target < 800 ? null : _save,
              child: Text(widget.existing == null
                  ? 'Start tracking'
                  : 'Update target'),
            ),
          ),
        ] else
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: EmptyState(
              compact: true,
              icon: HugeIcons.strokeRoundedTarget02,
              title: 'Fill in your numbers',
              message:
                  'Weight, height, age and sex — your maintenance calories '
                  'appear here as soon as they are in.',
            ),
          ),
      ],
    );
  }

  String _offsetLabel(int maintenance, int target) {
    final diff = target - maintenance;
    if (diff == 0) return 'Right at maintenance';
    return '${diff.abs()} kcal ${diff > 0 ? 'above' : 'below'} maintenance';
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, this.trailing});

  final String label;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style:
                    context.text.semibold13.copyWith(color: c.textSecondary)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// A compact two-option unit switch that sits on the field's label row.
class _UnitToggle extends StatelessWidget {
  const _UnitToggle({
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: AppRadii.rPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < options.length; i++)
            GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: 5),
                decoration: BoxDecoration(
                  color: i == selectedIndex ? c.primary : Colors.transparent,
                  borderRadius: AppRadii.rPill,
                ),
                child: Text(
                  options[i],
                  style: context.text.semibold13.copyWith(
                    color:
                        i == selectedIndex ? c.onPrimary : c.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DirectionTile extends StatelessWidget {
  const _DirectionTile({
    required this.direction,
    required this.selected,
    required this.onTap,
  });

  final GoalDirection direction;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.primary : c.surfaceSunken,
      borderRadius: AppRadii.rLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rLg,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
          child: Center(
            child: Text(
              direction.label,
              style: context.text.semibold16
                  .copyWith(color: selected ? c.onPrimary : c.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.primary : c.surfaceSunken,
      borderRadius: AppRadii.rPill,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.rPill,
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg, vertical: AppSpacing.md),
          child: Text(
            label,
            style: context.text.semibold13
                .copyWith(color: selected ? c.onPrimary : c.textSecondary),
          ),
        ),
      ),
    );
  }
}

class _MacroChip extends StatelessWidget {
  const _MacroChip({
    required this.label,
    required this.grams,
    required this.color,
  });

  final String label;
  final int grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: AppRadii.rMd,
        ),
        child: Column(
          children: [
            Text('$grams g',
                style: context.text.numericMd.copyWith(color: c.textPrimary)),
            const SizedBox(height: 2),
            Text(label,
                style: context.text.medium12.copyWith(color: c.textSecondary)),
          ],
        ),
      ),
    );
  }
}
