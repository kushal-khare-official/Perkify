import 'package:flutter/material.dart';

enum DealSortOption {
  discountHighest('Highest Discount'),
  expiringSoonest('Expiring Soonest'),
  brandAZ('Brand A-Z'),
  newest('Newest First');

  const DealSortOption(this.label);
  final String label;
}

class DealFilterBar extends StatelessWidget {
  const DealFilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final DealSortOption selected;
  final ValueChanged<DealSortOption> onChanged;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: DealSortOption.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final option = DealSortOption.values[index];
          final isSelected = option == selected;

          return FilterChip(
            label: Text(option.label),
            selected: isSelected,
            onSelected: (_) => onChanged(option),
          );
        },
      ),
    );
  }
}
