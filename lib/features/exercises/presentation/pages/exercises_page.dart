import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../cubit/exercise_catalog_cubit.dart';
import '../widgets/exercise_card.dart';
import '../widgets/exercise_detail_sheet.dart';
import '../widgets/exercise_filter_sheet.dart';

/// Browse / search / filter the exercise catalog. Tap an exercise for details;
/// add your own via the custom-exercise creator.
@RoutePage()
class ExercisesPage extends StatefulWidget {
  const ExercisesPage({super.key});

  @override
  State<ExercisesPage> createState() => _ExercisesPageState();
}

class _ExercisesPageState extends State<ExercisesPage> {
  final ExerciseCatalogCubit _cubit = getIt<ExerciseCatalogCubit>();
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _cubit.close();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Exercises'),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.sm),
              child: IconButton(
                onPressed: () => context.router.push(const CustomExerciseRoute()),
                icon: Icon(HugeIcons.strokeRoundedAdd01, color: c.textPrimary),
                style: IconButton.styleFrom(backgroundColor: c.surfaceSunken),
                tooltip: 'Create custom exercise',
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.xs,
                  AppSpacing.screen,
                  AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: AppSearchField(
                        controller: _search,
                        hint: 'Search exercises',
                        onChanged: _cubit.search,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    BlocBuilder<ExerciseCatalogCubit, ExerciseCatalogState>(
                      buildWhen: (a, b) =>
                          a.category != b.category || a.equipment != b.equipment,
                      builder: (context, state) => _FilterButton(
                        count: state.activeFilterCount,
                        onTap: () => showExerciseFilterSheet(context, _cubit),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: BlocBuilder<ExerciseCatalogCubit, ExerciseCatalogState>(
                  builder: (context, state) {
                    if (state.loading) {
                      return Center(
                        child: CircularProgressIndicator(color: c.primary),
                      );
                    }
                    final items = state.filtered;
                    if (items.isEmpty) {
                      return EmptyState(
                        icon: HugeIcons.strokeRoundedSearch01,
                        title: 'No exercises found',
                        message: state.hasFilters
                            ? 'Try adjusting your search or filters.'
                            : 'Your catalog is empty.',
                        action: state.hasFilters
                            ? ElevatedButton(
                                onPressed: () {
                                  _search.clear();
                                  _cubit.clearFilters();
                                },
                                child: const Text('Clear filters'),
                              )
                            : null,
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screen,
                        0,
                        AppSpacing.screen,
                        AppSpacing.huge,
                      ),
                      physics: const BouncingScrollPhysics(),
                      itemCount: items.length + 1,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: Text(
                              '${items.length} exercise${items.length == 1 ? '' : 's'}',
                              style: context.text.semibold13.copyWith(color: c.textTertiary),
                            ),
                          );
                        }
                        final exercise = items[index - 1];
                        return ExerciseCard(
                          exercise: exercise,
                          onTap: () => showExerciseDetailSheet(context, exercise),
                          trailing: Icon(
                            HugeIcons.strokeRoundedArrowRight01,
                            size: 18,
                            color: c.textTertiary,
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A square filter button that mirrors the search field's height and shows a
/// badge with the number of active filters. Turns ink when any filter is on.
class _FilterButton extends StatelessWidget {
  const _FilterButton({required this.count, required this.onTap});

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
