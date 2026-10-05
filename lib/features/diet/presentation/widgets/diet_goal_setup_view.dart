import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../cubit/diet_goal_cubit.dart';
import '../cubit/diet_goal_state.dart';

/// Interactive, zero-friction diet goal onboarding & calculator screen.
class DietGoalSetupView extends StatefulWidget {
  const DietGoalSetupView({
    super.key,
    this.isEditing = false,
    this.onCompleted,
  });

  /// True if invoked from settings to update existing targets.
  final bool isEditing;
  final VoidCallback? onCompleted;

  @override
  State<DietGoalSetupView> createState() => _DietGoalSetupViewState();
}

class _DietGoalSetupViewState extends State<DietGoalSetupView> {
  int _selectedTab = 0; // 0: Smart Calculator, 1: Enter Manually

  // Manual controllers
  late final TextEditingController _caloriesController;
  late final TextEditingController _proteinController;
  late final TextEditingController _carbsController;
  late final TextEditingController _fatController;

  @override
  void initState() {
    super.initState();
    final cubit = context.read<DietGoalCubit>();
    final active = cubit.state.activeGoal;

    _caloriesController = TextEditingController(
      text: (active?.targetCalories ?? 2200).toString(),
    );
    _proteinController = TextEditingController(
      text: (active?.proteinGrams ?? 160).toString(),
    );
    _carbsController = TextEditingController(
      text: (active?.carbsGrams ?? 220).toString(),
    );
    _fatController = TextEditingController(
      text: (active?.fatGrams ?? 65).toString(),
    );
  }

  @override
  void dispose() {
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocConsumer<DietGoalCubit, DietGoalState>(
      listener: (context, state) {
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: c.danger,
            ),
          );
        } else if (!state.isSaving && state.hasGoal) {
          widget.onCompleted?.call();
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            backgroundColor: c.background,
            elevation: 0,
            leading: widget.isEditing
                ? IconButton(
                    icon: Icon(Icons.arrow_back, color: c.textPrimary),
                    onPressed: () => Navigator.of(context).pop(),
                  )
                : null,
            title: Text(
              widget.isEditing ? 'Update Targets' : 'Personalize Nutrition',
              style: TextStyle(
                color: c.textPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            centerTitle: true,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Subtitle
                  Text(
                    widget.isEditing
                        ? 'Adjust your daily calorie & macronutrient targets.'
                        : 'Set your science-backed daily targets in 30 seconds.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Mode Switcher Tabs
                  _buildModeTabs(c),
                  const SizedBox(height: 24),

                  if (_selectedTab == 0)
                    _buildCalculatorSection(context, state, c)
                  else
                    _buildManualSection(c),

                  const SizedBox(height: 28),

                  // CTA Button
                  ElevatedButton(
                    onPressed: state.isSaving ? null : () => _handleSave(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: c.primary,
                      foregroundColor: c.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: state.isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            widget.isEditing ? 'Save Changes' : 'Save & Start Tracking',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),

                  if (!widget.isEditing) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: state.isSaving
                          ? null
                          : () {
                              HapticFeedback.lightImpact();
                              context.read<DietGoalCubit>().saveBaselineDefault();
                            },
                      child: Text(
                        'Skip for now (Use standard 2,000 kcal)',
                        style: TextStyle(
                          color: c.textTertiary,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModeTabs(AppColors c) {
    return Container(
      decoration: BoxDecoration(
        color: c.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _TabButton(
              title: 'Smart Calculator',
              isSelected: _selectedTab == 0,
              icon: Icons.auto_awesome,
              onTap: () {
                setState(() => _selectedTab = 0);
                HapticFeedback.selectionClick();
              },
            ),
          ),
          Expanded(
            child: _TabButton(
              title: 'Enter Manually',
              isSelected: _selectedTab == 1,
              icon: Icons.edit_outlined,
              onTap: () {
                setState(() => _selectedTab = 1);
                HapticFeedback.selectionClick();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalculatorSection(
    BuildContext context,
    DietGoalState state,
    AppColors c,
  ) {
    final cubit = context.read<DietGoalCubit>();
    final targets = state.calculatedTargets;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Goal Selection
        _SectionHeader(title: '1. Primary Goal', colors: c),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _GoalChip(
                label: 'Cut',
                subtitle: 'Fat Loss',
                icon: Icons.local_fire_department_rounded,
                isSelected: state.calculatorGoalType == DietGoalType.cut,
                onTap: () => cubit.updateCalculator(goalType: DietGoalType.cut),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _GoalChip(
                label: 'Maintain',
                subtitle: 'Recomp',
                icon: Icons.balance_rounded,
                isSelected: state.calculatorGoalType == DietGoalType.maintain,
                onTap: () => cubit.updateCalculator(goalType: DietGoalType.maintain),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _GoalChip(
                label: 'Bulk',
                subtitle: 'Build Mass',
                icon: Icons.fitness_center_rounded,
                isSelected: state.calculatorGoalType == DietGoalType.bulk,
                onTap: () => cubit.updateCalculator(goalType: DietGoalType.bulk),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 2. Bodyweight Stepper
        _SectionHeader(title: '2. Current Weight', colors: c),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: c.border),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: state.calculatorWeightKg > 40
                        ? () {
                            HapticFeedback.selectionClick();
                            cubit.updateCalculator(
                              weightKg: (state.calculatorWeightKg - 0.5),
                            );
                          }
                        : null,
                    icon: Icon(Icons.remove_circle_outline, color: c.primary, size: 28),
                  ),
                  Text(
                    '${state.calculatorWeightKg.toStringAsFixed(1)} kg',
                    style: TextStyle(
                      color: c.textPrimary,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                  ),
                  IconButton(
                    onPressed: state.calculatorWeightKg < 180
                        ? () {
                            HapticFeedback.selectionClick();
                            cubit.updateCalculator(
                              weightKg: (state.calculatorWeightKg + 0.5),
                            );
                          }
                        : null,
                    icon: Icon(Icons.add_circle_outline, color: c.primary, size: 28),
                  ),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: c.primary,
                  inactiveTrackColor: c.borderStrong,
                  thumbColor: c.primary,
                  overlayColor: c.primary.withAlpha(50),
                  trackHeight: 4,
                ),
                child: Slider(
                  value: state.calculatorWeightKg.clamp(40.0, 150.0),
                  min: 40.0,
                  max: 150.0,
                  divisions: 220,
                  onChanged: (val) {
                    cubit.updateCalculator(weightKg: val);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // 3. Activity Level
        _SectionHeader(title: '3. Activity Level', colors: c),
        const SizedBox(height: 8),
        ...ActivityLevel.values.map((lvl) {
          final isSelected = state.calculatorActivity == lvl;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                cubit.updateCalculator(activity: lvl);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected ? c.primarySoft : c.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? c.primary : c.border,
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: isSelected ? c.primary : c.textTertiary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lvl.label,
                            style: TextStyle(
                              color: isSelected ? c.textPrimary : c.textSecondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            lvl.description,
                            style: TextStyle(
                              color: c.textTertiary,
                              fontSize: 11.5,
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
        }),
        const SizedBox(height: 20),

        // Target Preview Card
        if (targets != null) ...[
          _SectionHeader(title: 'Calculated Target Preview', colors: c),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [c.surfaceElevated, c.surface],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.borderStrong),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Daily Intake Target',
                      style: TextStyle(
                        color: c.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: c.primarySoft,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        state.calculatorGoalType.label.toUpperCase(),
                        style: TextStyle(
                          color: c.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '${targets.targetCalories}',
                      style: TextStyle(
                        color: c.primary,
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'kcal / day',
                      style: TextStyle(
                        color: c.textSecondary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _MacroBadge(
                        label: 'PROTEIN',
                        value: '${targets.proteinGrams}g',
                        subtitle: '${targets.proteinGrams * 4} kcal',
                        color: const Color(0xFF38B000),
                        colors: c,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MacroBadge(
                        label: 'CARBS',
                        value: '${targets.carbsGrams}g',
                        subtitle: '${targets.carbsGrams * 4} kcal',
                        color: const Color(0xFFFFB703),
                        colors: c,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _MacroBadge(
                        label: 'FAT',
                        value: '${targets.fatGrams}g',
                        subtitle: '${targets.fatGrams * 9} kcal',
                        color: const Color(0xFFFB8500),
                        colors: c,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildManualSection(AppColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(title: 'Direct Macro Targets', colors: c),
        const SizedBox(height: 12),
        _ManualInputField(
          controller: _caloriesController,
          label: 'Daily Calories',
          unit: 'kcal',
          icon: Icons.local_fire_department_rounded,
          colors: c,
        ),
        const SizedBox(height: 12),
        _ManualInputField(
          controller: _proteinController,
          label: 'Protein Target',
          unit: 'g',
          icon: Icons.fitness_center_rounded,
          colors: c,
        ),
        const SizedBox(height: 12),
        _ManualInputField(
          controller: _carbsController,
          label: 'Carbohydrates Target',
          unit: 'g',
          icon: Icons.grain_rounded,
          colors: c,
        ),
        const SizedBox(height: 12),
        _ManualInputField(
          controller: _fatController,
          label: 'Fat Target',
          unit: 'g',
          icon: Icons.water_drop_rounded,
          colors: c,
        ),
      ],
    );
  }

  void _handleSave(BuildContext context) {
    HapticFeedback.mediumImpact();
    final cubit = context.read<DietGoalCubit>();

    if (_selectedTab == 0) {
      cubit.saveCalculatedGoal();
    } else {
      final calories = int.tryParse(_caloriesController.text.trim()) ?? 2000;
      final protein = int.tryParse(_proteinController.text.trim()) ?? 150;
      final carbs = int.tryParse(_carbsController.text.trim()) ?? 200;
      final fat = int.tryParse(_fatController.text.trim()) ?? 65;

      cubit.saveManualGoal(
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
      );
    }
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.title,
    required this.isSelected,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final bool isSelected;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? c.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withAlpha(20),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? c.primary : c.textTertiary,
            ),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? c.textPrimary : c.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.colors});

  final String title;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: TextStyle(
        color: colors.textSecondary,
        fontWeight: FontWeight.w700,
        fontSize: 12.5,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _GoalChip extends StatelessWidget {
  const _GoalChip({
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final String subtitle;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? c.primarySoft : c.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? c.primary : c.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isSelected ? c.primary : c.textSecondary,
              size: 24,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? c.textPrimary : c.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(
                color: c.textTertiary,
                fontSize: 10.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MacroBadge extends StatelessWidget {
  const _MacroBadge({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.colors,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surfaceSunken,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  color: colors.textTertiary,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            subtitle,
            style: TextStyle(
              color: colors.textTertiary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _ManualInputField extends StatelessWidget {
  const _ManualInputField({
    required this.controller,
    required this.label,
    required this.unit,
    required this.icon,
    required this.colors,
  });

  final TextEditingController controller;
  final String label;
  final String unit;
  final IconData icon;
  final AppColors colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.primary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: colors.textTertiary,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextField(
                  controller: controller,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 4),
                    border: InputBorder.none,
                  ),
                ),
              ],
            ),
          ),
          Text(
            unit,
            style: TextStyle(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
