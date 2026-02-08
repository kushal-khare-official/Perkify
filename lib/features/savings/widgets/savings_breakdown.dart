import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:perkify/core/constants/categories.dart';

class SavingsBreakdown extends StatelessWidget {
  const SavingsBreakdown({
    super.key,
    required this.categoryAmounts,
  });

  final Map<DealCategory, double> categoryAmounts;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = categoryAmounts.values.fold<double>(0, (a, b) => a + b);

    if (total == 0) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Savings by Category', style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'No savings data yet',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      );
    }

    // Sort by amount descending
    final sorted = categoryAmounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Savings by Category', style: theme.textTheme.titleMedium),
        const SizedBox(height: 16),
        Row(
          children: [
            // Pie chart
            SizedBox(
              width: 120,
              height: 120,
              child: PieChart(
                PieChartData(
                  sections: sorted.map((entry) {
                    final percent = (entry.value / total * 100);
                    return PieChartSectionData(
                      value: entry.value,
                      color: entry.key.color,
                      radius: 20,
                      title: '',
                      badgeWidget: percent > 10
                          ? Text(
                              '${percent.toStringAsFixed(0)}%',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            )
                          : null,
                      badgePositionPercentageOffset: 0.5,
                    );
                  }).toList(),
                  sectionsSpace: 2,
                  centerSpaceRadius: 30,
                ),
              ),
            ),
            const SizedBox(width: 24),
            // Legend
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: sorted.take(5).map((entry) {
                  final percent = (entry.value / total * 100);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: entry.key.color,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            entry.key.label,
                            style: theme.textTheme.bodySmall,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          '${percent.toStringAsFixed(0)}%',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
