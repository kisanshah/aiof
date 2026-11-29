import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

class AppSegment<T> {
  const AppSegment({required this.value, required this.label, this.color});
  final T value;
  final String label;
  final Color? color;
}

/// A compact segmented selector. The selected segment fills with its accent
/// (or the brand primary) — used for set-type and small mode toggles.
class AppSegmentedControl<T> extends StatelessWidget {
  const AppSegmentedControl({
    super.key,
    required this.segments,
    required this.value,
    required this.onChanged,
  });

  final List<AppSegment<T>> segments;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: AppRadii.rMd,
        border: Border.all(color: c.border),
      ),
      child: Row(
        children: segments.map((seg) {
          final selected = seg.value == value;
          final accent = seg.color ?? c.primary;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(seg.value),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: AppMotion.fast,
                curve: AppMotion.standard,
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: selected ? accent : Colors.transparent,
                  borderRadius: AppRadii.rSm,
                ),
                alignment: Alignment.center,
                child: Text(
                  seg.label,
                  style: context.text.semibold13.copyWith(
                    color: selected ? c.onPrimary : c.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
