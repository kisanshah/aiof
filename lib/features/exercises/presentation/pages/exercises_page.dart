import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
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
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider(
      create: (_) => getIt<ExerciseCatalogCubit>(),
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
                child: Builder(
                  builder: (context) => Row(
                    children: [
                      Expanded(
                        child: AppSearchField(
                          controller: _search,
                          hint: 'Search exercises',
                          onChanged:
                              context.read<ExerciseCatalogCubit>().search,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      BlocBuilder<ExerciseCatalogCubit, ExerciseCatalogState>(
                        buildWhen: (a, b) =>
                            a.category != b.category ||
                            a.equipment != b.equipment,
                        builder: (context, state) => ExerciseFilterButton(
                          count: state.activeFilterCount,
                          onTap: () => showExerciseFilterSheet(
                              context, context.read<ExerciseCatalogCubit>()),
                        ),
                      ),
                    ],
                  ),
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
                                  context
                                      .read<ExerciseCatalogCubit>()
                                      .clearFilters();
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
                        AppSpacing.xxl,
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

