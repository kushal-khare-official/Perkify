import 'package:flutter/material.dart';
import 'package:perkify/core/utils/date_utils.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/features/deals/widgets/deal_card.dart';

class RecentDealsFeed extends StatelessWidget {
  const RecentDealsFeed({super.key, required this.deals, this.onDealTap});

  final List<Deal> deals;
  final ValueChanged<Deal>? onDealTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (deals.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Recently Found', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        ...List.generate(deals.length.clamp(0, 5), (index) {
          final deal = deals[index];
          return Padding(
            padding: EdgeInsets.only(bottom: index < deals.length - 1 ? 12 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 4),
                  child: Text(
                    AppDateUtils.timeAgo(deal.createdAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(
                        alpha: 0.45,
                      ),
                    ),
                  ),
                ),
                DealCard(deal: deal, onTap: () => onDealTap?.call(deal)),
              ],
            ),
          );
        }),
      ],
    );
  }
}
