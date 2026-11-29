import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';

/// A compact two-option unit switch that sits on a field's label row.
///
/// Used wherever a number can honestly be expressed two ways — kilos or
/// pounds, centimetres or feet, a scoop or the grams it weighs. The value
/// underneath never changes; only how it is written.
class UnitToggle extends StatelessWidget {
  const UnitToggle({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: AppRadii.rPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < options.length; i++)
            GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md, vertical: 5),
                decoration: BoxDecoration(
                  color: i == selectedIndex ? c.primary : Colors.transparent,
                  borderRadius: AppRadii.rPill,
                ),
                child: Text(
                  options[i],
                  style: context.text.semibold13.copyWith(
                    color: i == selectedIndex ? c.onPrimary : c.textSecondary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
