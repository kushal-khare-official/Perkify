import 'package:flutter/material.dart';
import 'package:perkify/core/theme/app_theme.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/features/deals/widgets/deal_card.dart';

class BestDealBanner extends StatelessWidget {
  const BestDealBanner({
    super.key,
    required this.deal,
    this.onTap,
  });

  final Deal deal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.local_fire_department_rounded,
              color: AppTheme.tertiaryCoral,
              size: 20,
            ),
            const SizedBox(width: 4),
            Text(
              'Best Deal',
              style: theme.textTheme.titleMedium?.copyWith(
                color: AppTheme.tertiaryCoral,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        DealCard(
          deal: deal,
          isBestDeal: true,
          onTap: onTap,
        ),
      ],
    );
  }
}
