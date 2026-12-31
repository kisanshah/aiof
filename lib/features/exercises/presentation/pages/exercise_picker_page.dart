import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../cubit/exercise_catalog_cubit.dart';
import '../widgets/exercise_card.dart';
import '../widgets/exercise_filter_sheet.dart';

/// Full-screen multi-select exercise picker. Pops with the list of selected
/// exercise ids. Reused by the routine builder to add exercises to a template.
@RoutePage()
class ExercisePickerPage extends StatefulWidget {
  const ExercisePickerPage({super.key});

  @override
  State<ExercisePickerPage> createState() => _ExercisePickerPageState();
}

class _ExercisePickerPageState extends State<ExercisePickerPage> {
  final TextEditingController _search = TextEditingController();
  final Set<String> _selected = {};

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _toggle(String id) {
    setState(() {
      _selected.contains(id) ? _selected.remove(id) : _selected.add(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider(
      create: (_) => getIt<ExerciseCatalogCubit>(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Add Exercises'),
          leading: IconButton(
            icon: const Icon(HugeIcons.strokeRoundedCancel01),
            onPressed: () => context.router.maybePop(),
          ),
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
                      return Center(child: CircularProgressIndicator(color: c.primary));
                    }
                    final items = state.filtered;
                    if (items.isEmpty) {
                      return const EmptyState(
                        icon: HugeIcons.strokeRoundedSearch01,
                        title: 'No exercises found',
                        message: 'Try adjusting your search or filters.',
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
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
                      itemBuilder: (context, index) {
                        final exercise = items[index];
                        final isSelected = _selected.contains(exercise.id);
                        return ExerciseCard(
                          exercise: exercise,
                          selected: isSelected,
                          onTap: () => _toggle(exercise.id),
                          trailing: _SelectCheck(selected: isSelected),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _selected.isEmpty
            ? null
            : Container(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screen,
                  AppSpacing.md,
                  AppSpacing.screen,
                  AppSpacing.md + MediaQuery.of(context).padding.bottom,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () =>
                        context.router.maybePop(_selected.toList()),
                    icon: const Icon(HugeIcons.strokeRoundedAdd01),
                    label: Text('Add ${_selected.length} '
                        'exercise${_selected.length == 1 ? '' : 's'}'),
                  ),
                ),
              ),
      ),
    );
  }
}

class _SelectCheck extends StatelessWidget {
  const _SelectCheck({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: selected ? c.primary : Colors.transparent,
        shape: BoxShape.circle,
        border: Border.all(
          color: selected ? c.primary : c.borderStrong,
          width: 1.5,
        ),
      ),
      child: selected
          ? Icon(HugeIcons.strokeRoundedTick02, size: 15, color: c.onPrimary)
          : null,
    );
  }
}
