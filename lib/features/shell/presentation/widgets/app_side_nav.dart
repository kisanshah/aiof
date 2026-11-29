import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';

/// Desktop/tablet sidebar navigation mirroring [AppBottomNav]'s five tabs.
class AppSideNav extends StatelessWidget {
  const AppSideNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.miniPlayer,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final Widget? miniPlayer;

  static const List<({IconData icon, String label})> _destinations = [
    (icon: HugeIcons.strokeRoundedNote01, label: 'Routines'),
    (icon: HugeIcons.strokeRoundedDumbbell01, label: 'Exercises'),
    (icon: HugeIcons.strokeRoundedRiceBowl01, label: 'Diet'),
    (icon: HugeIcons.strokeRoundedChartLineData01, label: 'Progress'),
    (icon: HugeIcons.strokeRoundedUserCircle, label: 'Account'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.border, width: 0.5)),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Text(
                'aiof',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: c.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: _destinations.length,
                separatorBuilder: (_, __) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  final item = _destinations[index];
                  final selected = currentIndex == index;
                  final color = selected ? c.primary : c.textSecondary;
                  return Material(
                    color: selected
                        ? c.primary.withValues(alpha: 0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => onTap(index),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(item.icon, size: 20, color: color),
                            const SizedBox(width: 12),
                            Text(
                              item.label,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: color,
                                    fontWeight: selected
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (miniPlayer != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: miniPlayer!,
              ),
          ],
        ),
      ),
    );
  }
}
