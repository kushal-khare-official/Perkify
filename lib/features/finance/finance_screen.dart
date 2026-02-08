import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/models/custom_category.dart';
import 'package:perkify/data/models/transaction.dart';
import 'package:perkify/data/repositories/transaction_repository.dart';
import 'package:perkify/features/finance/widgets/category_picker_sheet.dart';
import 'package:perkify/features/finance/widgets/category_spend_chart.dart';
import 'package:perkify/features/finance/widgets/monthly_trend_chart.dart';
import 'package:perkify/features/finance/widgets/spend_summary_card.dart';
import 'package:perkify/features/finance/widgets/top_merchants_list.dart';
import 'package:perkify/features/finance/widgets/transaction_tile.dart';
import 'package:perkify/ml/sms_processor.dart';
import 'package:perkify/providers/finance_providers.dart';

class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final spend = ref.watch(monthlySpendProvider);
    final lastSpend = ref.watch(lastMonthSpendProvider);
    final income = ref.watch(monthlyIncomeProvider);
    final investment = ref.watch(monthlyInvestmentProvider);
    final categoryData = ref.watch(spendByCategoryProvider);
    final transactions = ref.watch(recentTransactionsProvider);
    final merchants = ref.watch(topMerchantsProvider);
    final trend = ref.watch(monthlySpendTrendProvider);
    final customCats = ref.watch(customCategoriesProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        heroTag: 'finance_fab',
        onPressed: () => context.push('/finance/add'),
        child: const Icon(Icons.add_rounded),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(monthlySpendProvider);
            ref.invalidate(lastMonthSpendProvider);
            ref.invalidate(monthlyIncomeProvider);
            ref.invalidate(monthlyInvestmentProvider);
            ref.invalidate(spendByCategoryProvider);
            ref.invalidate(recentTransactionsProvider);
            ref.invalidate(topMerchantsProvider);
            ref.invalidate(monthlySpendTrendProvider);
          },
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: 100,
                ),
                sliver: SliverList.list(
                  children: [
                    // Header
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Finance',
                            style: theme.textTheme.headlineMedium,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => context.push('/settings'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Spend Summary Card
                    spend.when(
                      data: (s) => SpendSummaryCard(
                        monthlySpend: s,
                        lastMonthSpend: lastSpend.value ?? 0,
                        monthlyIncome: income.value ?? 0,
                        monthlyInvestment: investment.value ?? 0,
                      ),
                      loading: () => _shimmer(context),
                      error: (_, _) => SpendSummaryCard(
                        monthlySpend: 0,
                        lastMonthSpend: 0,
                        monthlyIncome: 0,
                        monthlyInvestment: 0,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Spending by Category
                    _sectionHeader(theme, 'Spending by Category'),
                    const SizedBox(height: 12),
                    categoryData.when(
                      data: (data) => CategorySpendChart(data: data),
                      loading: () => const SizedBox(
                        height: 180,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 24),

                    // Monthly Trend
                    _sectionHeader(theme, 'Monthly Trend'),
                    const SizedBox(height: 12),
                    trend.when(
                      data: (data) => MonthlyTrendChart(monthlyData: data),
                      loading: () => const SizedBox(
                        height: 200,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 24),

                    // Top Merchants
                    _sectionHeader(theme, 'Top Merchants'),
                    const SizedBox(height: 8),
                    merchants.when(
                      data: (data) => TopMerchantsList(merchants: data),
                      loading: () => const SizedBox(
                        height: 100,
                        child: Center(child: CircularProgressIndicator()),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 24),

                    // Recent Transactions
                    _sectionHeader(theme, 'Recent Transactions'),
                    const SizedBox(height: 8),
                    transactions.when(
                      data: (txns) {
                        if (txns.isEmpty) {
                          return _buildEmptyState(context);
                        }
                        // Build a lookup map for custom categories
                        final customCatMap = <int, CustomCategory>{};
                        final cats = customCats.value ?? [];
                        for (final c in cats) {
                          if (c.id != null) customCatMap[c.id!] = c;
                        }

                        return Column(
                          children: txns
                              .take(20)
                              .map((t) {
                            final cc = t.customCategoryId != null
                                ? customCatMap[t.customCategoryId]
                                : null;
                            return TransactionTile(
                              transaction: t,
                              customCategoryName: cc?.name,
                              customCategoryColor: cc?.color,
                              customCategoryIcon: cc?.icon,
                              customCategoryDisplayType: cc?.displayType,
                              onTap: t.smsId != null
                                  ? () => context.push(
                                        '/messages/detail/${t.smsId}',
                                      )
                                  : null,
                              onCategoryTap: t.id != null
                                  ? () => _onCategoryTap(
                                        context, ref, t)
                                  : null,
                            );
                          }).toList(),
                        );
                      },
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(),
                        ),
                      ),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onCategoryTap(
    BuildContext context,
    WidgetRef ref,
    FinancialTransaction txn,
  ) async {
    final result = await showCategoryPickerSheet(
      context,
      ref,
      currentCategory: txn.customCategoryId == null ? txn.category : null,
    );
    if (result == null || txn.id == null) return;

    final repo = ref.read(transactionRepositoryProvider);
    final overrideDao = ref.read(categoryOverrideDaoProvider);

    if (result.builtIn != null) {
      // Reclassify to built-in category
      await repo.updateCategory(txn.id!, builtIn: result.builtIn);
      // Save override for AI learning
      await overrideDao.upsert(
        merchant: txn.merchant,
        categoryIndex: result.builtIn!.index,
        customCategoryId: null,
      );
    } else if (result.customCategoryId != null) {
      // Reclassify to custom category
      await repo.updateCategory(txn.id!,
          customCategoryId: result.customCategoryId);
      // Save override for AI learning (custom has no built-in index)
      await overrideDao.upsert(
        merchant: txn.merchant,
        categoryIndex: null,
        customCategoryId: result.customCategoryId,
      );
    }

    // Reload overrides in the processor so future SMS uses new mapping
    ref.read(smsProcessorProvider).reloadOverrides();

    // Refresh finance data
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(spendByCategoryProvider);
    ref.invalidate(monthlySpendProvider);
    ref.invalidate(topMerchantsProvider);
  }

  Widget _sectionHeader(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _shimmer(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 150,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            size: 48,
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 12),
          Text(
            'No transactions detected yet',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Financial transactions from your SMS will appear here',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
