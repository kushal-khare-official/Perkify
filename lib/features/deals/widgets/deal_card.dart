import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:perkify/core/theme/app_theme.dart';
import 'package:perkify/core/utils/date_utils.dart';
import 'package:perkify/data/models/deal.dart';

class DealCard extends StatefulWidget {
  const DealCard({
    super.key,
    required this.deal,
    this.onTap,
    this.isBestDeal = false,
    this.compact = false,
  });

  final Deal deal;
  final VoidCallback? onTap;
  final bool isBestDeal;
  final bool compact;

  @override
  State<DealCard> createState() => _DealCardState();
}

class _DealCardState extends State<DealCard> {
  bool _codeRevealed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final deal = widget.deal;

    if (widget.compact) {
      return _buildCompactCard(context, theme, deal);
    }
    return _buildFullCard(context, theme, deal);
  }

  /// Compact card used in the horizontal "Expiring Soon" list.
  Widget _buildCompactCard(
    BuildContext context,
    ThemeData theme,
    Deal deal,
  ) {
    final categoryColor = deal.category.color;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: 220,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Left accent stripe
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: categoryColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                ),
              ),
            ),
            // Card content
            Padding(
              padding: const EdgeInsets.only(left: 14, right: 12, top: 10, bottom: 10),
              child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Brand + discount badge
            Row(
              children: [
                Expanded(
                  child: Text(
                    deal.brand,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryAmber,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    deal.discountDisplay,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            // Coupon code (or description)
            if (deal.couponCode != null)
              GestureDetector(
                onTap: () {
                  if (!_codeRevealed) {
                    setState(() => _codeRevealed = true);
                  } else {
                    _copyCode(context);
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: theme.colorScheme.primary.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _codeRevealed ? deal.couponCode! : deal.maskedCode,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                            letterSpacing: 1.2,
                            color: theme.colorScheme.primary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        _codeRevealed
                            ? Icons.copy_rounded
                            : Icons.visibility_rounded,
                        size: 13,
                        color: theme.colorScheme.primary,
                      ),
                    ],
                  ),
                ),
              ),
            // Category + expiry
            Row(
              children: [
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: categoryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      deal.category.label,
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                        color: categoryColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (deal.expiryDate != null) ...[
                  const SizedBox(width: 4),
                  Icon(
                    Icons.schedule_rounded,
                    size: 12,
                    color: AppDateUtils.isUrgent(deal.expiryDate)
                        ? AppTheme.tertiaryCoral
                        : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 2),
                  Flexible(
                    child: Text(
                      AppDateUtils.expiryCountdown(deal.expiryDate),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppDateUtils.isUrgent(deal.expiryDate)
                            ? AppTheme.tertiaryCoral
                            : theme.colorScheme.onSurface.withValues(alpha: 0.5),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
        ),
          ],
        ),
      ),
    );
  }

  /// Full card used in vertical lists (Top Deals, Recent, Category pages).
  Widget _buildFullCard(
    BuildContext context,
    ThemeData theme,
    Deal deal,
  ) {
    final categoryColor = deal.category.color;
    final isUrgent = AppDateUtils.isUrgent(deal.expiryDate);
    final isExpiringSoon = AppDateUtils.isExpiringSoon(deal.expiryDate);

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
          border: widget.isBestDeal
              ? Border.all(
                  color: AppTheme.tertiaryCoral.withValues(alpha: 0.6),
                  width: 2,
                )
              : Border(
                  left: BorderSide(color: categoryColor, width: 5),
                ),
        ),
        child: Padding(
                padding: const EdgeInsets.only(left: 14, right: 14, top: 14, bottom: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Top row: brand + discount badge
                    Row(
                      children: [
                        if (widget.isBestDeal) ...[
                          Icon(
                            Icons.local_fire_department_rounded,
                            color: AppTheme.tertiaryCoral,
                            size: 18,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Expanded(
                          child: Text(
                            deal.brand,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.secondaryAmber,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            deal.discountDisplay,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    // Coupon code box
                    if (deal.couponCode != null) ...[
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () {
                          if (!_codeRevealed) {
                            setState(() => _codeRevealed = true);
                          } else {
                            _copyCode(context);
                          }
                        },
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Container(
                            key: ValueKey(_codeRevealed),
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: theme.colorScheme.primary.withValues(
                                  alpha: 0.4,
                                ),
                                width: 1.5,
                                strokeAlign: BorderSide.strokeAlignInside,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    _codeRevealed
                                        ? deal.couponCode!
                                        : deal.maskedCode,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      letterSpacing: 1.5,
                                      color: theme.colorScheme.primary,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  _codeRevealed
                                      ? Icons.copy_rounded
                                      : Icons.visibility_rounded,
                                  size: 16,
                                  color: theme.colorScheme.primary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (!_codeRevealed)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Center(
                            child: Text(
                              'Tap to Reveal',
                              style: TextStyle(
                                fontSize: 10,
                                color: theme.colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                    ],
                    // Bottom row: category chip + expiry
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: categoryColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              deal.category.label,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: categoryColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        if (deal.expiryDate != null) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.schedule_rounded,
                            size: 13,
                            color: isUrgent
                                ? AppTheme.tertiaryCoral
                                : isExpiringSoon
                                    ? AppTheme.secondaryAmber
                                    : theme.colorScheme.onSurface
                                        .withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              AppDateUtils.expiryCountdown(deal.expiryDate),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: isUrgent
                                    ? AppTheme.tertiaryCoral
                                    : isExpiringSoon
                                        ? AppTheme.secondaryAmber
                                        : theme.colorScheme.onSurface
                                            .withValues(alpha: 0.5),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  void _copyCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: widget.deal.couponCode!));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Copied: ${widget.deal.couponCode}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
