import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/enums/enums.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../cubit/exercise_catalog_cubit.dart';

/// Opens the Exercises filter sheet. The [cubit] is passed in (rather than read
/// from context) because the modal route sits above the page's provider.
///
/// The sheet is draggable: it opens at ~two-thirds height and expands to full
/// screen when dragged to the top. Safe-area insets are handled inside the
/// sheet (not via `useSafeArea`) so the surface fills to the screen edges while
/// the handle clears the status bar and the footer button clears the home
/// indicator.
Future<void> showExerciseFilterSheet(
  BuildContext context,
  ExerciseCatalogCubit cubit,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: const _ExerciseFilterSheet(),
    ),
  );
}

/// A square filter button that mirrors the search field's height and shows a
/// badge with the number of active filters. Stays soft-gray; the active cue is
/// a darker icon plus a small ink count badge.
class ExerciseFilterButton extends StatelessWidget {
  const ExerciseFilterButton({
    super.key,
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final active = count > 0;
    return Material(
      color: c.surfaceSunken,
      borderRadius: AppRadii.rMd,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 50,
          height: 50,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(
                HugeIcons.strokeRoundedFilterHorizontal,
                size: 22,
                color: active ? c.textPrimary : c.textSecondary,
              ),
              if (active)
                Positioned(
                  top: 7,
                  right: 7,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 15),
                    height: 15,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: c.primary,
                      borderRadius: AppRadii.rPill,
                      border: Border.all(color: c.surfaceSunken, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$count',
                      style: context.text.custom(
                        size: 9.5,
                        weight: 700,
                        color: c.onPrimary,
                        height: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExerciseFilterSheet extends StatefulWidget {
  const _ExerciseFilterSheet();

  @override
  State<_ExerciseFilterSheet> createState() => _ExerciseFilterSheetState();
}

class _ExerciseFilterSheetState extends State<_ExerciseFilterSheet> {
  static const double _initial = 0.66;
  double _extent = _initial;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final viewPadding = MediaQuery.viewPaddingOf(context);
    // Ease the status-bar inset in only as the sheet nears full height, so a
    // partial sheet has no dead space above the handle.
    final topProgress = ((_extent - 0.9) / 0.1).clamp(0.0, 1.0);
    final topPad = viewPadding.top * topProgress;

    return NotificationListener<DraggableScrollableNotification>(
      onNotification: (n) {
        if ((n.extent - _extent).abs() > 0.004) {
          setState(() => _extent = n.extent);
        }
        return false;
      },
      child: DraggableScrollableSheet(
        initialChildSize: _initial,
        minChildSize: 0.45,
        maxChildSize: 1.0,
        expand: false,
        snap: true,
        snapSizes: const [_initial],
        builder: (context, scrollController) {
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
                      SizedBox(height: topPad),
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
                      _Footer(count: count, bottomInset: viewPadding.bottom),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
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
  const _Footer({required this.count, required this.bottomInset});
  final int count;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.md + bottomInset,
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
