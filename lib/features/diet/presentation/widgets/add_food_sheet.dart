import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/day_totals.dart';
import '../cubit/food_search_cubit.dart';
import 'food_amount_controls.dart';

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
  final _searchCubit = getIt<FoodSearchCubit>();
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
    _searchCubit.close();
    _searchController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  /// Opens on what you've logged before — after a week that's most of what
  /// anyone eats, and it turns logging into one tap.
  Future<void> _loadRecent() async {
    await _searchCubit.loadRecent();
    if (!mounted) return;
    setState(() {
      _recent = _searchCubit.state.recent;
      _loading = false;
    });
  }

  Future<void> _search(String term) async {
    await _searchCubit.search(term);
    if (mounted) setState(() => _results = _searchCubit.state.results);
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
            FoodRow(food: food, onTap: () => _select(food)),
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
            MeasuredInput(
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
                StepButton(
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
                StepButton(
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
                    MacroReadout(
                        label: 'P',
                        grams: food.protein * _servings,
                        color: c.protein),
                    MacroReadout(
                        label: 'C',
                        grams: food.carbs * _servings,
                        color: c.carbs),
                    MacroReadout(
                        label: 'F', grams: food.fat * _servings, color: c.fat),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          MealPicker(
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
