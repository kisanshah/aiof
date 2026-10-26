import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import '../../../../core/theme/theme.dart';

/// The app's custom bottom navigation: three tabs balanced around a prominent
/// center Start button. [miniPlayer] reserves the slot above the bar for the
/// Phase-3 floating workout mini-player.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.onStart,
    this.miniPlayer,
    this.dietEnabled = false,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onStart;
  final Widget? miniPlayer;
  final bool dietEnabled;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (miniPlayer != null) miniPlayer!,
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border(top: BorderSide(color: c.border, width: 0.5)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 68,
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
                  _StartButton(onTap: onStart),
                  if (dietEnabled)
                    Expanded(
                      child: _NavItem(
                        icon: HugeIcons.strokeRoundedApple01,
                        label: 'Diet',
                        selected: currentIndex == 2,
                        onTap: () => onTap(2),
                      ),
                    ),
                  Expanded(
                    child: _NavItem(
                      icon: HugeIcons.strokeRoundedChartLineData01,
                      label: 'Progress',
                      selected: currentIndex == (dietEnabled ? 3 : 2),
                      onTap: () => onTap(dietEnabled ? 3 : 2),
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
    final color = selected ? c.primary : c.textTertiary;
    return Material(
      color: Colors.transparent,
      child: InkResponse(
        onTap: onTap,
        radius: 48,
        splashColor: c.primary.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                  letterSpacing: selected ? 0.2 : 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StartButton extends StatefulWidget {
  const _StartButton({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<_StartButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: GestureDetector(
        onTapDown: (_) => _controller.forward(),
        onTapUp: (_) => _controller.reverse(),
        onTapCancel: () => _controller.reverse(),
        onTap: widget.onTap,
        child: ScaleTransition(
          scale: Tween<double>(begin: 1, end: 0.92).animate(_controller),
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: c.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: c.primary.withValues(alpha: 0.3),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Icon(
              HugeIcons.strokeRoundedPlay,
              color: c.onPrimary,
              size: 28,
            ),
          ),
        ),
      ),
    );
  }
}
