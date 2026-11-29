import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../data/food_repository.dart';
import '../../domain/day_totals.dart';
import 'macro_line.dart';
import 'unit_toggle.dart';

/// What the user picked: a catalog food and how many servings of it, or a
/// calorie-only estimate for something that can't be looked up.
class FoodChoice {
  const FoodChoice.food(this.food, this.servings, this.mealType)
      : estimateName = null,
        estimateCalories = null;

  const FoodChoice.estimate(
      this.estimateName, this.estimateCalories, this.mealType)
      : food = null,
        servings = 1;

  final FoodEntry? food;
  final double servings;
  final String? estimateName;
  final double? estimateCalories;

  /// Always chosen by the user. The clock is a bad proxy — plenty of people
  /// sit down at night and log the whole day at once.
  final MealType mealType;
}

Future<FoodChoice?> showAddFoodSheet(
  BuildContext context, {
  required MealType initialMeal,
}) {
  return showAppBottomSheet<FoodChoice>(
    context,
    isScrollControlled: true,
    builder: (_) => _AddFoodSheet(initialMeal: initialMeal),
  );
}

class _AddFoodSheet extends StatefulWidget {
  const _AddFoodSheet({required this.initialMeal});

  final MealType initialMeal;

  @override
  State<_AddFoodSheet> createState() => _AddFoodSheetState();
}

class _AddFoodSheetState extends State<_AddFoodSheet> {
  final _repository = getIt<FoodRepository>();
  final _searchController = TextEditingController();

  List<FoodEntry> _results = const [];
  List<FoodEntry> _recent = const [];
  FoodEntry? _selected;

  /// Always in the food's base unit — pieces, grams or millilitres. The field
  /// may be showing scoops, but what is held and stored is the real amount.
  double _amount = 1;
  final _amountController = TextEditingController();

  /// Whether the field is currently written in the food's named portion
  /// (scoops, spoons, glasses) rather than its base unit.
  bool _inPortions = false;
  bool _loading = true;
  late MealType _meal = widget.initialMeal;

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  /// Opens on what you've logged before — after a week that's most of what
  /// anyone eats, and it turns logging into one tap.
  Future<void> _loadRecent() async {
    final recent = await _repository.recentFoods();
    if (!mounted) return;
    setState(() {
      _recent = recent;
      _loading = false;
    });
  }

  Future<void> _search(String term) async {
    if (term.trim().isEmpty) {
      setState(() => _results = const []);
      return;
    }
    final results = await _repository.search(term);
    if (mounted) setState(() => _results = results);
  }

  void _select(FoodEntry food) {
    final portion = food.portionGrams;
    setState(() {
      _selected = food;
      // Open in whatever the food is normally taken in: one scoop, one glass,
      // one piece — falling back to a 100 g / 100 ml portion.
      _inPortions = portion != null && portion > 0;
      _amount = _inPortions
          ? portion!
          : (isMeasuredUnit(food.servingLabel) ? kWeighedServing : 1);
      _writeAmount(food);
    });
  }

  /// Renders [_amount] into the field in whichever unit is selected.
  void _writeAmount(FoodEntry food) {
    final portion = food.portionGrams;
    final shown =
        _inPortions && portion != null && portion > 0 ? _amount / portion : _amount;
    _amountController.text = shown == shown.roundToDouble()
        ? shown.round().toString()
        : shown.toStringAsFixed(1);
  }

  void _setInPortions(FoodEntry food, bool inPortions) {
    if (inPortions == _inPortions) return;
    setState(() => _inPortions = inPortions);
    // The amount itself does not move — only how it is written.
    _writeAmount(food);
  }

  double get _servings =>
      servingsForAmount(_amount, _selected?.servingLabel ?? 'piece');

  @override
  Widget build(BuildContext context) {
    final selected = _selected;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SheetHandle(),
            SheetHeader(
              title: selected == null ? 'Add food' : selected.name,
              subtitle: selected == null
                  ? 'Search, or pick something you eat often'
                  : _servingSubtitle(selected),
              onClose: () => selected == null
                  ? Navigator.of(context).pop()
                  : setState(() => _selected = null),
            ),
            if (selected != null)
              Expanded(child: _amountStep(context, selected))
            else
              Expanded(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xl),
                      child: AppSearchField(
                        controller: _searchController,
                        hint: 'Search foods',
                        onChanged: _search,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Expanded(child: _listStep(context, scrollController)),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  String _servingSubtitle(FoodEntry food) {
    if (isMeasuredUnit(food.servingLabel)) {
      return 'per ${kWeighedServing.round()} ${food.servingLabel}';
    }
    final grams = food.servingGrams;
    return grams == null ? 'per piece' : 'per piece · about ${grams.round()} g';
  }

  Widget _listStep(BuildContext context, ScrollController controller) {
    final searching = _searchController.text.trim().isNotEmpty;
    final items = searching ? _results : _recent;

    final c = context.colors;
    if (_loading) {
      return Center(child: CircularProgressIndicator(color: c.primary));
    }

    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xxl),
      children: [
        if (!searching && _recent.isNotEmpty) ...[
          Text('RECENT',
              style: context.text.overline.copyWith(color: c.textTertiary)),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xl),
            child: EmptyState(
              compact: true,
              icon: HugeIcons.strokeRoundedSearch01,
              title: searching ? 'Nothing matched' : 'Nothing logged yet',
              message: searching
                  ? 'Add it as your own food, or log a rough estimate.'
                  : 'Search for what you ate — the foods you use will show '
                      'up here afterwards.',
            ),
          )
        else
          for (final food in items)
            _FoodRow(food: food, onTap: () => _select(food)),
        const SizedBox(height: AppSpacing.lg),
        // The escape hatch for restaurant plates and someone else's cooking:
        // a roughly-right day beats an abandoned one.
        OutlinedButton.icon(
          onPressed: _logEstimate,
          icon: const Icon(HugeIcons.strokeRoundedEdit02, size: 18),
          label: const Text('Log a rough estimate'),
        ),
      ],
    );
  }

  Widget _amountStep(BuildContext context, FoodEntry food) {
    final c = context.colors;
    final calories = roundCalories(food.calories * _servings);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xxl),
      child: Column(
        children: [
          Text(
            isMeasuredUnit(food.servingLabel) ? 'How much?' : 'How many?',
            style: context.text.regular14.copyWith(color: c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          // Counted foods get a stepper; weighed and poured ones get a real
          // amount, because nobody eats "1.5 servings" of rice.
          if (isMeasuredUnit(food.servingLabel))
            _MeasuredInput(
              unit: food.servingLabel,
              controller: _amountController,
              portionLabel: food.portionLabel,
              portionGrams: food.portionGrams,
              inPortions: _inPortions,
              amount: _amount,
              onUnitChanged: (value) => _setInPortions(food, value),
              onChanged: (typed) {
                final portion = food.portionGrams;
                setState(() => _amount =
                    _inPortions && portion != null ? typed * portion : typed);
              },
            )
          else ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _StepButton(
                  icon: HugeIcons.strokeRoundedMinusSign,
                  // Half steps so half a chapati is loggable.
                  onTap: _amount > 0.5
                      ? () => setState(() => _amount -= 0.5)
                      : null,
                ),
                SizedBox(
                  width: 110,
                  child: Text(
                    formatServings(_amount),
                    textAlign: TextAlign.center,
                    style:
                        context.text.numericXl.copyWith(color: c.textPrimary),
                  ),
                ),
                _StepButton(
                  icon: HugeIcons.strokeRoundedAdd01,
                  onTap: () => setState(() => _amount += 0.5),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              _amount == 1 ? 'piece' : 'pieces',
              style: context.text.medium12.copyWith(color: c.textTertiary),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: c.surfaceSunken,
              borderRadius: AppRadii.rLg,
            ),
            child: Column(
              children: [
                Text('$calories kcal',
                    style:
                        context.text.numericLg.copyWith(color: c.textPrimary)),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _MacroReadout(
                        label: 'P',
                        grams: food.protein * _servings,
                        color: c.protein),
                    _MacroReadout(
                        label: 'C',
                        grams: food.carbs * _servings,
                        color: c.carbs),
                    _MacroReadout(
                        label: 'F', grams: food.fat * _servings, color: c.fat),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _MealPicker(
            selected: _meal,
            onChanged: (meal) => setState(() => _meal = meal),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(context)
                  .pop(FoodChoice.food(food, _servings, _meal)),
              child: const Text('Add'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _logEstimate() async {
    final nameController =
        TextEditingController(text: _searchController.text.trim());
    final caloriesController = TextEditingController();

    final choice = await showAppBottomSheet<FoodChoice>(
      context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHandle(),
            SheetHeader(
              title: 'Rough estimate',
              subtitle: 'For food you can\'t look up',
              onClose: () => Navigator.of(sheetContext).pop(),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl, 0, AppSpacing.xl, AppSpacing.xl),
              child: Column(
                children: [
                  TextField(
                    controller: nameController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration:
                        const InputDecoration(hintText: 'Restaurant thali'),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: caloriesController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                        hintText: '800', suffixText: 'kcal'),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        final name = nameController.text.trim();
                        final calories =
                            double.tryParse(caloriesController.text.trim());
                        if (name.isEmpty || calories == null || calories <= 0) {
                          return;
                        }
                        Navigator.of(sheetContext)
                            .pop(FoodChoice.estimate(name, calories, _meal));
                      },
                      child: const Text('Add'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    caloriesController.dispose();
    if (choice != null && mounted) Navigator.of(context).pop(choice);
  }
}

/// A typed amount in grams or millilitres, with quick jumps to the portions
/// people actually serve.
class _MeasuredInput extends StatelessWidget {
  const _MeasuredInput({
    required this.unit,
    required this.controller,
    required this.amount,
    required this.inPortions,
    required this.onChanged,
    required this.onUnitChanged,
    this.portionLabel,
    this.portionGrams,
  });

  final String unit;
  final TextEditingController controller;

  /// Always in the base unit, whatever the field is showing.
  final double amount;
  final bool inPortions;

  /// Reports the number as typed, in the selected unit.
  final ValueChanged<double> onChanged;
  final ValueChanged<bool> onUnitChanged;

  /// The food's own portion, where it has one — a scoop, a tsp, a glass.
  final String? portionLabel;
  final double? portionGrams;

  void _set(double valueInSelectedUnit) {
    controller.text = valueInSelectedUnit == valueInSelectedUnit.roundToDouble()
        ? valueInSelectedUnit.round().toString()
        : valueInSelectedUnit.toStringAsFixed(1);
    onChanged(valueInSelectedUnit);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final portion = portionGrams;
    final label = portionLabel;
    final hasPortion = portion != null && portion > 0 && label != null;
    final showingPortions = hasPortion && inPortions;

    // Quick values in whichever unit is selected — scoops are counted, grams
    // are not.
    final chips = showingPortions
        ? const [1.0, 2.0, 3.0]
        : const [50.0, 100.0, 150.0, 200.0];

    return Column(
      children: [
        if (hasPortion)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: UnitToggle(
              options: [label, unit],
              selectedIndex: inPortions ? 0 : 1,
              onChanged: (i) => onUnitChanged(i == 0),
            ),
          ),
        SizedBox(
          width: 180,
          child: TextField(
            controller: controller,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            textAlign: TextAlign.center,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
            ],
            style: context.text.numericXl.copyWith(color: c.textPrimary),
            decoration: InputDecoration(
              suffixText: showingPortions ? label : unit,
            ),
            onChanged: (value) => onChanged(double.tryParse(value) ?? 0),
          ),
        ),
        if (hasPortion) ...[
          const SizedBox(height: AppSpacing.xs),
          // The other unit, always in view: whichever way you log, you can see
          // what it comes to.
          Text(
            showingPortions
                ? '= ${amount.round()} $unit'
                : _portionHint(amount, portion, label),
            style: context.text.medium12.copyWith(color: c.textTertiary),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          alignment: WrapAlignment.center,
          children: [
            for (final value in chips)
              GestureDetector(
                onTap: () => _set(value),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: c.surfaceSunken,
                    borderRadius: AppRadii.rPill,
                  ),
                  child: Text(
                    '${value.round()} ${showingPortions ? label : unit}',
                    style: context.text.semibold13
                        .copyWith(color: c.textSecondary),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  /// Translates a typed amount back into the food's own portion, so the
  /// relationship between "30 g" and "a scoop" stays visible either way.
  static String _portionHint(double amount, double portion, String label) {
    if (amount <= 0) return '1 $label = ${portion.round()} g';
    final count = amount / portion;
    final rounded = (count * 2).round() / 2;
    if ((count - rounded).abs() > 0.05 || rounded == 0) {
      return '1 $label = ${portion.round()} g';
    }
    final text = rounded == rounded.roundToDouble()
        ? rounded.round().toString()
        : rounded.toStringAsFixed(1);
    return '= $text $label';
  }
}


/// Which meal the entry belongs to. Shown on the way in rather than inferred:
/// the time of day says nothing about when the food was eaten.
class _MealPicker extends StatelessWidget {
  const _MealPicker({required this.selected, required this.onChanged});

  final MealType selected;
  final ValueChanged<MealType> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('MEAL',
            style: context.text.overline.copyWith(color: c.textTertiary)),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final meal in MealType.values)
              GestureDetector(
                onTap: () => onChanged(meal),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: meal == selected ? c.primary : c.surfaceSunken,
                    borderRadius: AppRadii.rPill,
                  ),
                  child: Text(
                    meal.label,
                    style: context.text.semibold13.copyWith(
                      color:
                          meal == selected ? c.onPrimary : c.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// "per 100 g · 1 scoop = 30 g" — the conversion is worth showing in the list,
/// because it is what makes the number on the right usable.
String _rowSubtitle(FoodEntry food) {
  final buffer = StringBuffer();
  buffer.write(isMeasuredUnit(food.servingLabel)
      ? 'per ${kWeighedServing.round()} ${food.servingLabel}'
      : 'per piece');
  final label = food.portionLabel;
  final grams = food.portionGrams;
  if (label != null && grams != null) {
    buffer.write(' · 1 $label = ${grams.round()} ${food.servingLabel}');
  }
  if (food.isCustom) buffer.write(' · yours');
  return buffer.toString();
}

class _FoodRow extends StatelessWidget {
  const _FoodRow({required this.food, required this.onTap});

  final FoodEntry food;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadii.rMd,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(food.name,
                      style: context.text.semibold16
                          .copyWith(color: c.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    _rowSubtitle(food),
                    style: context.text.regular13
                        .copyWith(color: c.textSecondary),
                  ),
                  const SizedBox(height: 3),
                  MacroLine(
                    protein: food.protein,
                    carbs: food.carbs,
                    fat: food.fat,
                    compact: true,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${roundCalories(food.calories)}',
                    style:
                        context.text.numericMd.copyWith(color: c.textPrimary)),
                Text('kcal',
                    style:
                        context.text.medium10.copyWith(color: c.textTertiary)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onTap != null;
    return InkResponse(
      onTap: onTap,
      radius: 32,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: enabled ? c.borderStrong : c.border),
        ),
        child: Icon(icon,
            size: 22, color: enabled ? c.textPrimary : c.textTertiary),
      ),
    );
  }
}

class _MacroReadout extends StatelessWidget {
  const _MacroReadout({
    required this.label,
    required this.grams,
    required this.color,
  });

  final String label;
  final double grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text('$label ${grams.round()} g',
              style: context.text.medium12.copyWith(color: c.textSecondary)),
        ],
      ),
    );
  }
}
