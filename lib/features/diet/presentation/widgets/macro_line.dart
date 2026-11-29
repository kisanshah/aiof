import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';

/// A compact `P 24 · C 2 · F 2` readout.
///
/// Shown on every food row and every logged entry, because calories alone
/// don't say whether something is worth eating — 120 kcal of whey and 120 kcal
/// of biscuits are the same number and completely different foods. The letters
/// carry the same colours as the macro bars on the day summary so the two read
/// as one system.
class MacroLine extends StatelessWidget {
  const MacroLine({
    super.key,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.compact = false,
  });

  final double protein;
  final double carbs;
  final double fat;

  /// Drops the unit suffix where space is tight.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = context.text.medium12.copyWith(color: c.textTertiary);
    final suffix = compact ? '' : ' g';

    Widget part(String label, double grams, Color color) {
      return RichText(
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label ',
              style: context.text.medium12.copyWith(color: color),
            ),
            TextSpan(text: '${grams.round()}$suffix', style: style),
          ],
        ),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        part('P', protein, c.protein),
        Text('  ·  ', style: style),
        part('C', carbs, c.carbs),
        Text('  ·  ', style: style),
        part('F', fat, c.fat),
      ],
    );
  }
}
