import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/theme.dart';

/// The app's custom bottom navigation with four tabs. [miniPlayer] reserves
/// the slot above the bar for the floating workout mini-player.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.miniPlayer,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final Widget? miniPlayer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (miniPlayer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              0,
              AppSpacing.md,
              AppSpacing.sm,
            ),
            child: miniPlayer!,
          ),
        // Floating rounded bar, lifted clear of the screen edge.
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Container(
              height: 66,
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: AppRadii.rXxl,
                boxShadow: AppElevation.level2(c, dark: context.isDark),
              ),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: _NavItem(
                      icon: HugeIcons.strokeRoundedNote01,
                      label: 'Routines',
                      selected: currentIndex == 0,
                      onTap: () => onTap(0),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: HugeIcons.strokeRoundedDumbbell01,
                      label: 'Exercises',
                      selected: currentIndex == 1,
                      onTap: () => onTap(1),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: HugeIcons.strokeRoundedChartLineData01,
                      label: 'Progress',
                      selected: currentIndex == 2,
                      onTap: () => onTap(2),
                    ),
                  ),
                  Expanded(
                    child: _NavItem(
                      icon: HugeIcons.strokeRoundedSettings01,
                      label: 'Account',
                      selected: currentIndex == 3,
                      onTap: () => onTap(3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkResponse(
          onTap: onTap,
          radius: 46,
          splashColor: c.primary.withValues(alpha: 0.06),
          highlightColor: Colors.transparent,
          child: Center(
            child: AnimatedContainer(
              duration: AppMotion.fast,
              curve: AppMotion.standard,
              height: 46,
              width: selected ? 58 : 46,
              decoration: BoxDecoration(
                color: selected ? c.primary : Colors.transparent,
                borderRadius: AppRadii.rPill,
              ),
              child: Icon(
                icon,
                size: 23,
                color: selected ? c.onPrimary : c.textTertiary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
