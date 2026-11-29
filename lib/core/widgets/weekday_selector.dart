import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Seven circular day toggles for choosing suggested reminder days.
/// Values follow [DateTime.weekday] (Mon = 1 … Sun = 7).
class WeekdaySelector extends StatelessWidget {
  const WeekdaySelector({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final Set<int> selected;
  final ValueChanged<Set<int>> onChanged;

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: List.generate(7, (i) {
        final day = i + 1;
        final isOn = selected.contains(day);
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == 6 ? 0 : AppSpacing.sm),
            child: GestureDetector(
              onTap: () {
                final next = Set<int>.from(selected);
                isOn ? next.remove(day) : next.add(day);
                onChanged(next);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                height: 44,
                decoration: BoxDecoration(
                  color: isOn ? c.primary : c.surfaceSunken,
                  borderRadius: AppRadii.rMd,
                  border: Border.all(color: isOn ? c.primary : c.border),
                ),
                alignment: Alignment.center,
                child: Text(
                  _labels[i],
                  style: context.text.semibold16.copyWith(
                    color: isOn ? c.onPrimary : c.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
