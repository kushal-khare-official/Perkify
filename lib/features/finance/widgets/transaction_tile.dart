import 'package:flutter/material.dart';
import 'package:perkify/data/models/custom_category.dart';
import 'package:perkify/data/models/transaction.dart';

class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    this.onTap,
    this.onCategoryTap,
    this.customCategoryName,
    this.customCategoryColor,
    this.customCategoryIcon,
    this.customCategoryDisplayType,
  });

  final FinancialTransaction transaction;
  final VoidCallback? onTap;
  final VoidCallback? onCategoryTap;

  /// If the transaction has a custom category, these provide its display info.
  final String? customCategoryName;
  final Color? customCategoryColor;
  final IconData? customCategoryIcon;
  final CategoryDisplayType? customCategoryDisplayType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cat = transaction.category;
    final hasCustomCat =
        transaction.customCategoryId != null && customCategoryName != null;

    final displayColor = hasCustomCat
        ? (customCategoryColor ?? const Color(0xFF90A4AE))
        : _categoryColor(transaction.category);
    final displayIcon = hasCustomCat
        ? (customCategoryIcon ?? Icons.category_rounded)
        : _categoryIcon(transaction.category);
    final displayLabel =
        hasCustomCat ? customCategoryName! : transaction.category.label;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            // Category icon
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: displayColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(displayIcon, size: 20, color: displayColor),
            ),
            const SizedBox(width: 12),
            // Merchant + category
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          transaction.merchant,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (transaction.isRefund) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Refund',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: Colors.orange[800],
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  // Tappable category chip
                  GestureDetector(
                    onTap: onCategoryTap,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            displayLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: displayColor.withValues(alpha: 0.8),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (onCategoryTap != null) ...[
                          const SizedBox(width: 2),
                          Icon(
                            Icons.edit_rounded,
                            size: 11,
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.35),
                          ),
                        ],
                        if (transaction.paymentMethod !=
                            PaymentMethod.other) ...[
                          Text(
                            ' · ${_paymentMethodLabel(transaction.paymentMethod)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface
                                  .withValues(alpha: 0.4),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Amount
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${hasCustomCat ? _customAmountPrefix(customCategoryDisplayType) : _amountPrefix(cat)}₹${_formatAmount(transaction.amount)}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: transaction.isRefund
                        ? Colors.orange
                        : hasCustomCat
                            ? _customAmountColor(customCategoryDisplayType)
                            : _amountColor(cat),
                    decoration: transaction.isRefund
                        ? TextDecoration.lineThrough
                        : null,
                  ),
                ),
                Text(
                  _formatDate(transaction.date),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color:
                        theme.colorScheme.onSurface.withValues(alpha: 0.4),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _customAmountPrefix(CategoryDisplayType? type) => switch (type) {
        CategoryDisplayType.investment || CategoryDisplayType.transfer => '',
        CategoryDisplayType.credit => '+',
        _ => '-',
      };

  Color _customAmountColor(CategoryDisplayType? type) => switch (type) {
        CategoryDisplayType.investment => Colors.blue,
        CategoryDisplayType.credit => Colors.green,
        CategoryDisplayType.transfer => Colors.grey,
        _ => Colors.red,
      };

  String _amountPrefix(SpendCategory cat) => switch (cat) {
        SpendCategory.investments || SpendCategory.transfers => '',
        SpendCategory.salary ||
        SpendCategory.investmentWithdrawal => '+',
        _ => '-',
      };

  Color _amountColor(SpendCategory cat) => switch (cat) {
        SpendCategory.investments => Colors.blue,
        SpendCategory.salary ||
        SpendCategory.investmentWithdrawal => Colors.green,
        SpendCategory.transfers => Colors.grey,
        _ => Colors.red,
      };

  Color _categoryColor(SpendCategory cat) => switch (cat) {
        SpendCategory.food => const Color(0xFFFF9100),
        SpendCategory.shopping => const Color(0xFF00C853),
        SpendCategory.transport => const Color(0xFF2979FF),
        SpendCategory.bills => const Color(0xFF546E7A),
        SpendCategory.entertainment => const Color(0xFFFF4081),
        SpendCategory.health => const Color(0xFF00BCD4),
        SpendCategory.travel => const Color(0xFF7C4DFF),
        SpendCategory.transfers => const Color(0xFF78909C),
        SpendCategory.subscriptions => const Color(0xFFE040FB),
        SpendCategory.investments => const Color(0xFF6200EA),
        SpendCategory.salary => const Color(0xFF00E676),
        SpendCategory.creditCardBill => const Color(0xFFD50000),
        SpendCategory.investmentWithdrawal => const Color(0xFF00897B),
        SpendCategory.other => const Color(0xFF90A4AE),
      };

  IconData _categoryIcon(SpendCategory cat) => switch (cat) {
        SpendCategory.food => Icons.restaurant_rounded,
        SpendCategory.shopping => Icons.shopping_bag_rounded,
        SpendCategory.transport => Icons.directions_car_rounded,
        SpendCategory.bills => Icons.receipt_long_rounded,
        SpendCategory.entertainment => Icons.movie_rounded,
        SpendCategory.health => Icons.local_hospital_rounded,
        SpendCategory.travel => Icons.flight_rounded,
        SpendCategory.transfers => Icons.swap_horiz_rounded,
        SpendCategory.subscriptions => Icons.subscriptions_rounded,
        SpendCategory.investments => Icons.trending_up_rounded,
        SpendCategory.salary => Icons.account_balance_wallet_rounded,
        SpendCategory.creditCardBill => Icons.credit_card_rounded,
        SpendCategory.investmentWithdrawal => Icons.savings_rounded,
        SpendCategory.other => Icons.category_rounded,
      };

  String _paymentMethodLabel(PaymentMethod m) => switch (m) {
        PaymentMethod.upi => 'UPI',
        PaymentMethod.card => 'Card',
        PaymentMethod.netbanking => 'NetBanking',
        PaymentMethod.wallet => 'Wallet',
        PaymentMethod.cash => 'Cash',
        PaymentMethod.other => '',
      };

  String _formatAmount(double amount) {
    if (amount >= 100000) {
      return '${(amount / 100000).toStringAsFixed(1)}L';
    }
    return amount.toStringAsFixed(amount == amount.roundToDouble() ? 0 : 2);
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}';
  }
}
