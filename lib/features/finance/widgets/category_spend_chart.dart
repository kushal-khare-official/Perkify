import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:perkify/data/models/transaction.dart';

class CategorySpendChart extends StatelessWidget {
  const CategorySpendChart({super.key, required this.data});

  final Map<SpendCategory, double> data;

  static const _colors = [
    Color(0xFF00C853), // food
    Color(0xFF2979FF), // shopping
    Color(0xFFFF9100), // transport
    Color(0xFF546E7A), // bills
    Color(0xFFFF4081), // entertainment
    Color(0xFF00BCD4), // health
    Color(0xFF7C4DFF), // travel
    Color(0xFF90A4AE), // other
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (data.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text(
            'No spending data yet',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
        ),
      );
    }

    final sorted = data.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final total = sorted.fold(0.0, (sum, e) => sum + e.value);

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(
              sections: sorted.asMap().entries.map((entry) {
                final idx = entry.key;
                final e = entry.value;
                final pct = total > 0 ? (e.value / total * 100) : 0;
                return PieChartSectionData(
                  value: e.value,
                  color: _colors[idx % _colors.length],
                  radius: 50,
                  title: pct > 5 ? '${pct.toStringAsFixed(0)}%' : '',
                  titleStyle: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                );
              }).toList(),
              centerSpaceRadius: 32,
              sectionsSpace: 2,
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Legend
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: sorted.asMap().entries.take(6).map((entry) {
            final idx = entry.key;
            final e = entry.value;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: _colors[idx % _colors.length],
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  e.key.label,
                  style: theme.textTheme.labelSmall,
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }
}
