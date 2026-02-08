import 'package:flutter/material.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/features/deals/widgets/deal_card.dart';

class TopDealsSection extends StatelessWidget {
  const TopDealsSection({
    super.key,
    required this.deals,
    this.onDealTap,
    this.onSeeAll,
  });

  final List<Deal> deals;
  final ValueChanged<Deal>? onDealTap;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (deals.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Top Deals for You',
                style: theme.textTheme.titleLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton(
              onPressed: onSeeAll,
              child: const Text('See All'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...List.generate(deals.length.clamp(0, 5), (index) {
          return Padding(
            padding: EdgeInsets.only(bottom: index < deals.length - 1 ? 12 : 0),
            child: DealCard(
              deal: deals[index],
              isBestDeal: index == 0,
              onTap: () => onDealTap?.call(deals[index]),
            ),
          );
        }),
      ],
    );
  }
}
