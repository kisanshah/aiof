import 'package:flutter/material.dart';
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
  double _servings = 1;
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
    setState(() {
      _selected = food;
      _servings = 1;
    });
  }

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
    final grams = food.servingGrams;
    final unit = '1 ${food.servingLabel}';
    return grams == null ? unit : '$unit · about ${grams.round()} g';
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
          Text('How many?',
              style: context.text.regular14.copyWith(color: c.textSecondary)),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _StepButton(
                icon: HugeIcons.strokeRoundedMinusSign,
                // Half steps so half a bowl is loggable; never below one.
                onTap: _servings > 0.5
                    ? () => setState(() => _servings -= 0.5)
                    : null,
              ),
              SizedBox(
                width: 110,
                child: Text(
                  formatServings(_servings),
                  textAlign: TextAlign.center,
                  style: context.text.numericXl.copyWith(color: c.textPrimary),
                ),
              ),
              _StepButton(
                icon: HugeIcons.strokeRoundedAdd01,
                onTap: () => setState(() => _servings += 0.5),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            food.servingLabel,
            style: context.text.medium12.copyWith(color: c.textTertiary),
          ),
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
                    'per ${food.servingLabel}'
                    '${food.isCustom ? ' · yours' : ''}',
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
