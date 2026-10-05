import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../cubit/pantry_cubit.dart';

/// Sheet to create a custom food item or home recipe and add it to the pantry.
class CreateCustomFoodSheet extends StatefulWidget {
  const CreateCustomFoodSheet({super.key});

  static Future<void> show(BuildContext context) {
    final cubit = context.read<PantryCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const CreateCustomFoodSheet(),
      ),
    );
  }

  @override
  State<CreateCustomFoodSheet> createState() => _CreateCustomFoodSheetState();
}

class _CreateCustomFoodSheetState extends State<CreateCustomFoodSheet> {
  final _nameController = TextEditingController();
  final _servingSizeController = TextEditingController(text: '100');
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();

  FoodCategory _category = FoodCategory.dish;
  String _servingUnit = 'g';
  final List<String> _units = ['g', 'ml', 'katori', 'bowl', 'serving', 'piece', 'scoop'];

  @override
  void dispose() {
    _nameController.dispose();
    _servingSizeController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Title
              Text(
                'Add Custom Food or Dish',
                style: TextStyle(
                  color: c.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Add mom’s home recipes or local staples directly to your pantry.',
                style: TextStyle(color: c.textSecondary, fontSize: 12),
              ),
              const SizedBox(height: 18),

              // Food Name
              _buildTextField(
                controller: _nameController,
                label: 'Food / Dish Name',
                hint: 'e.g. Mom’s Dal, Protein Smoothie',
                colors: c,
              ),
              const SizedBox(height: 14),

              // Category Selector
              Text(
                'Category',
                style: TextStyle(color: c.textTertiary, fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: FoodCategory.values.map((cat) {
                    final isSelected = _category == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text('${cat.emoji} ${cat.label}'),
                        selected: isSelected,
                        selectedColor: c.primarySoft,
                        backgroundColor: c.surfaceSunken,
                        labelStyle: TextStyle(
                          color: isSelected ? c.primary : c.textSecondary,
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                        onSelected: (val) {
                          if (val) setState(() => _category = cat);
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),

              // Serving Size & Unit Row
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: _buildTextField(
                      controller: _servingSizeController,
                      label: 'Serving Size',
                      hint: '100',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      colors: c,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Unit',
                          style: TextStyle(
                            color: c.textTertiary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: c.surfaceSunken,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _servingUnit,
                              isExpanded: true,
                              dropdownColor: c.surfaceElevated,
                              items: _units.map((unit) {
                                return DropdownMenuItem(
                                  value: unit,
                                  child: Text(
                                    unit,
                                    style: TextStyle(color: c.textPrimary, fontSize: 14),
                                  ),
                                );
                              }).toList(),
                              onChanged: (val) {
                                if (val != null) setState(() => _servingUnit = val);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Macro Inputs Grid
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _caloriesController,
                      label: 'Calories (kcal)',
                      hint: '250',
                      keyboardType: TextInputType.number,
                      colors: c,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildTextField(
                      controller: _proteinController,
                      label: 'Protein (g)',
                      hint: '15.0',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      colors: c,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildTextField(
                      controller: _carbsController,
                      label: 'Carbs (g)',
                      hint: '30.0',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      colors: c,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildTextField(
                      controller: _fatController,
                      label: 'Fat (g)',
                      hint: '8.0',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      colors: c,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // Save Action
              ElevatedButton(
                onPressed: () => _handleSave(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.primary,
                  foregroundColor: c.onPrimary,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Save to My Pantry',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required AppColors colors,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: colors.textTertiary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: TextStyle(color: colors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: colors.textTertiary, fontSize: 13),
            filled: true,
            fillColor: colors.surfaceSunken,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }

  void _handleSave(BuildContext context) {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final servingSize = double.tryParse(_servingSizeController.text.trim()) ?? 100.0;
    final calories = int.tryParse(_caloriesController.text.trim()) ?? 0;
    final protein = double.tryParse(_proteinController.text.trim()) ?? 0.0;
    final carbs = double.tryParse(_carbsController.text.trim()) ?? 0.0;
    final fat = double.tryParse(_fatController.text.trim()) ?? 0.0;

    HapticFeedback.mediumImpact();
    context.read<PantryCubit>().createCustomFood(
          name: name,
          category: _category,
          servingSize: servingSize,
          servingUnit: _servingUnit,
          calories: calories,
          protein: protein,
          carbs: carbs,
          fat: fat,
        );

    Navigator.of(context).pop();
  }
}
