import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../cubit/exercise_catalog_cubit.dart';

/// Opens the Exercises filter sheet. The [cubit] is passed in (rather than read
/// from context) because the modal route sits above the page's provider.
///
/// The sheet is draggable: it opens at ~two-thirds height and expands to full
/// screen when dragged to the top.
Future<void> showExerciseFilterSheet(
  BuildContext context,
  ExerciseCatalogCubit cubit,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: const _ExerciseFilterSheet(),
    ),
  );
}

class _ExerciseFilterSheet extends StatelessWidget {
  const _ExerciseFilterSheet();

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.66,
      minChildSize: 0.45,
      maxChildSize: 1.0,
      expand: false,
      snap: true,
      snapSizes: const [0.66],
      builder: (context, scrollController) {
        final c = context.colors;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.xxl),
            ),
            boxShadow: AppElevation.level3(c, dark: context.isDark),
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppRadii.xxl),
            ),
            child: BlocBuilder<ExerciseCatalogCubit, ExerciseCatalogState>(
              builder: (context, state) {
                final cubit = context.read<ExerciseCatalogCubit>();
                final count = state.filtered.length;
                final hasFilters = state.activeFilterCount > 0;
                return Column(
                  children: [
                    const SheetHandle(),
                    _Header(
                      activeCount: state.activeFilterCount,
                      onReset: hasFilters ? cubit.resetFilters : null,
                    ),
                    Expanded(
                      child: ListView(
                        controller: scrollController,
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.xl,
                          AppSpacing.sm,
                          AppSpacing.xl,
                          AppSpacing.xl,
                        ),
                        children: [
                          _FilterGroup(
                            title: 'Muscle group',
                            child: Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                ChoiceChip(
                                  label: const Text('All'),
                                  selected: state.category == null,
                                  onSelected: (_) => cubit.setCategory(null),
                                ),
                                for (final cat in MuscleCategory.values)
                                  ChoiceChip(
                                    label: Text(cat.label),
                                    avatar: Icon(cat.icon, size: 16),
                                    selected: state.category == cat,
                                    onSelected: (_) => cubit.setCategory(cat),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          _FilterGroup(
                            title: 'Equipment',
                            child: Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                ChoiceChip(
                                  label: const Text('Any'),
                                  selected: state.equipment == null,
                                  onSelected: (_) => cubit.setEquipment(null),
                                ),
                                for (final eq in Equipment.values)
                                  ChoiceChip(
                                    label: Text(eq.label),
                                    avatar: Icon(eq.icon, size: 16),
                                    selected: state.equipment == eq,
                                    onSelected: (_) => cubit.setEquipment(eq),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    _Footer(count: count),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.activeCount, this.onReset});

  final int activeCount;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Filters',
                    style: context.text.bold22.copyWith(color: c.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  activeCount > 0 ? '$activeCount active' : 'Narrow the catalog',
                  style: context.text.regular13.copyWith(color: c.textSecondary),
                ),
              ],
            ),
          ),
          if (onReset != null)
            TextButton(onPressed: onReset, child: const Text('Reset')),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(top: BorderSide(color: c.border)),
      ),
      child: SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Show $count exercise${count == 1 ? '' : 's'}'),
        ),
      ),
    );
  }
}

class _FilterGroup extends StatelessWidget {
  const _FilterGroup({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: context.text.overline.copyWith(color: c.textTertiary),
        ),
        const SizedBox(height: AppSpacing.md),
        child,
      ],
    );
  }
}
