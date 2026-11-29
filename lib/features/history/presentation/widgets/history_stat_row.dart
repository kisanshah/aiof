import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';

/// One cell of a [HistoryStatRow]. Values arrive pre-formatted so the strip
/// stays unaware of units and locales.
class HistoryStat {
  const HistoryStat({required this.value, required this.label});

  final String value;
  final String label;
}

/// Evenly divided numeric strip shared by the history card and the detail
/// header, so both surfaces report the same figures in the same order.
class HistoryStatRow extends StatelessWidget {
  const HistoryStatRow({
    super.key,
    required this.stats,
    this.emphasised = false,
  });

  final List<HistoryStat> stats;
  final bool emphasised;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final valueStyle =
        (emphasised ? context.text.numericLg : context.text.numericMd)
            .copyWith(color: c.textPrimary);

    return Row(
      children: [
        for (var i = 0; i < stats.length; i++) ...[
          if (i > 0)
            Container(
              width: 1,
              height: emphasised ? AppSpacing.xxxl : AppSpacing.xxl,
              color: c.border,
            ),
          Expanded(
            child: Column(
              children: [
                FittedBox(child: Text(stats[i].value, style: valueStyle)),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  stats[i].label,
                  style: context.text.medium12.copyWith(color: c.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
