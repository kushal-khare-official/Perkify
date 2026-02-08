import 'package:flutter/material.dart';
import 'package:perkify/core/theme/app_theme.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/features/deals/widgets/deal_card.dart';

class ExpiringSoonList extends StatelessWidget {
  const ExpiringSoonList({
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
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(theme),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.cardTheme.color,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  size: 40,
                  color: AppTheme.primaryTeal.withValues(alpha: 0.5),
                ),
                const SizedBox(height: 8),
                Text(
                  'No deals expiring soon',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(theme),
        const SizedBox(height: 12),
        SizedBox(
          height: 145,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: deals.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              return DealCard(
                deal: deals[index],
                compact: true,
                onTap: () => onDealTap?.call(deals[index]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
      children: [
        const Icon(
          Icons.local_fire_department_rounded,
          color: AppTheme.tertiaryCoral,
          size: 22,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Expiring Soon',
            style: theme.textTheme.titleLarge,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (deals.isNotEmpty)
          TextButton(
            onPressed: onSeeAll,
            child: const Text('See All'),
          ),
      ],
    );
  }
}
