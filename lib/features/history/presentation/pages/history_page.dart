import 'package:auto_route/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/history_models.dart';
import '../cubit/history_cubit.dart';
import '../widgets/history_card.dart';

/// The workout archive — every finished session, grouped by month and newest
/// first, with the filter the user last picked.
@RoutePage()
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  final HistoryCubit _cubit = getIt<HistoryCubit>();

  @override
  void initState() {
    super.initState();
    _cubit.load();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _openDetail(WorkoutHistoryEntry entry) {
    context.router.push(HistoryDetailRoute(sessionId: entry.sessionId));
  }

  Future<void> _confirmDelete(WorkoutHistoryEntry entry) async {
    final c = context.colors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete workout?'),
        content: Text(
          '"${entry.title}" and everything logged in it will be permanently '
          'removed. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('Cancel', style: TextStyle(color: c.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text('Delete', style: TextStyle(color: c.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) await _cubit.delete(entry.sessionId);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(title: const Text('History')),
        body: BlocBuilder<HistoryCubit, HistoryState>(
          builder: (context, state) {
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screen,
                    AppSpacing.sm,
                    AppSpacing.screen,
                    AppSpacing.md,
                  ),
                  child: AppSegmentedControl<HistoryFilter>(
                    value: state.filter,
                    onChanged: _cubit.setFilter,
                    segments: [
                      for (final filter in HistoryFilter.values)
                        AppSegment(value: filter, label: filter.label),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator.adaptive(
                    color: c.primary,
                    onRefresh: _cubit.load,
                    child: state.isLoading && state.isEmpty
                        ? Center(
                            child: CircularProgressIndicator(color: c.primary))
                        : state.isEmpty
                            ? _EmptyHistory(filter: state.filter)
                            : _HistoryList(
                                state: state,
                                onOpen: _openDetail,
                                onDelete: _confirmDelete,
                              ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  const _HistoryList({
    required this.state,
    required this.onOpen,
    required this.onDelete,
  });

  final HistoryState state;
  final ValueChanged<WorkoutHistoryEntry> onOpen;
  final ValueChanged<WorkoutHistoryEntry> onDelete;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        0,
        AppSpacing.screen,
        AppSpacing.huge,
      ),
      physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics()),
      children: [
        for (final group in state.grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.sm,
              bottom: AppSpacing.md,
            ),
            child: SectionHeader(
              title: group.key,
              subtitle: group.value.length == 1
                  ? '1 workout'
                  : '${group.value.length} workouts',
            ),
          ),
          for (final entry in group.value)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: HistoryCard(
                entry: entry,
                onTap: () => onOpen(entry),
                onDelete: () => onDelete(entry),
              ),
            ),
        ],
      ],
    );
  }
}

/// Scrollable so pull-to-refresh still works with nothing to show.
class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({required this.filter});

  final HistoryFilter filter;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics()),
      children: [
        const SizedBox(height: AppSpacing.huge),
        EmptyState(
          icon: HugeIcons.strokeRoundedDumbbell01,
          title: filter == HistoryFilter.all
              ? 'No workouts yet'
              : 'Nothing in the last ${filter.label}',
          message: filter == HistoryFilter.all
              ? 'Finish a session and it will show up here with your numbers.'
              : 'Widen the range, or log a workout to start the streak.',
        ),
      ],
    );
  }
}
