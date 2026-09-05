import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../cubit/exercise_catalog_cubit.dart';
import '../widgets/catalog_filter_bar.dart';
import '../widgets/exercise_card.dart';
import '../widgets/exercise_detail_sheet.dart';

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
                child: AppSearchField(
                  controller: _search,
                  hint: 'Search exercises',
                  onChanged: _cubit.search,
                ),
              ),
              BlocBuilder<ExerciseCatalogCubit, ExerciseCatalogState>(
                buildWhen: (a, b) =>
                    a.category != b.category || a.equipment != b.equipment,
                builder: (context, state) => CatalogFilterBar(
                  category: state.category,
                  equipment: state.equipment,
                  onCategory: (v) => _cubit.toggleCategory(v),
                  onEquipment: (v) => _cubit.toggleEquipment(v),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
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
                            ? AppButton(
                                label: 'Clear filters',
                                variant: AppButtonVariant.secondary,
                                expand: false,
                                onPressed: () {
                                  _search.clear();
                                  _cubit.clearFilters();
                                },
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
                              style: AppTypography.label.copyWith(color: c.textTertiary),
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
