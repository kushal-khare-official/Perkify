import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/core/theme/app_theme.dart';
import 'package:perkify/data/repositories/deal_repository.dart';
import 'package:perkify/features/savings/widgets/badges_grid.dart';
import 'package:perkify/features/savings/widgets/savings_breakdown.dart';
import 'package:perkify/features/savings/widgets/savings_chart.dart';
import 'package:perkify/providers/deal_providers.dart';

/// Monthly savings for the current year.
final _yearMonthlySavingsProvider =
    FutureProvider<Map<int, double>>((ref) async {
  final repo = ref.watch(dealRepositoryProvider);
  final year = DateTime.now().year;
  final map = <int, double>{};
  for (int m = 1; m <= 12; m++) {
    map[m] = await repo.getMonthlySavings(year, m);
  }
  return map;
});

/// Savings by category.
final _savingsByCategoryProvider =
    FutureProvider<Map<DealCategory, double>>((ref) async {
  return ref.watch(dealRepositoryProvider).getSavingsByCategory();
});

/// Total savings count (number of times user saved).
final _savingsCountProvider = FutureProvider<int>((ref) async {
  return ref.watch(dealRepositoryProvider).getSavingsCount();
});

class SavingsDetailScreen extends ConsumerWidget {
  const SavingsDetailScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final totalSavings = ref.watch(totalSavingsProvider);
    final monthlySavings = ref.watch(_yearMonthlySavingsProvider);
    final categoryBreakdown = ref.watch(_savingsByCategoryProvider);
    final savingsCount = ref.watch(_savingsCountProvider);

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList.list(
                children: [
                  // Back button
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      Text('Savings', style: theme.textTheme.titleLarge),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Lifetime savings hero
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: isDark
                          ? AppTheme.savingsHeroGradientDark
                          : AppTheme.savingsHeroGradient,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryTeal
                              .withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Lifetime Savings',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.75),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        totalSavings.when(
                          data: (amount) => Text(
                            '₹${amount.toStringAsFixed(0)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1,
                            ),
                          )
                              .animate()
                              .fadeIn(duration: 600.ms)
                              .slideY(begin: 0.3, end: 0, duration: 600.ms),
                          loading: () => const Text(
                            '...',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                            ),
                          ),
                          error: (_, _) => const Text(
                            '₹0',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Monthly chart
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: monthlySavings.when(
                        data: (data) => SavingsChart(monthlySavings: data),
                        loading: () => const SizedBox(
                          height: 200,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (_, _) =>
                            const Center(child: Text('Failed to load chart')),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Category breakdown
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: categoryBreakdown.when(
                        data: (data) =>
                            SavingsBreakdown(categoryAmounts: data),
                        loading: () => const SizedBox(
                          height: 150,
                          child: Center(child: CircularProgressIndicator()),
                        ),
                        error: (_, _) => const Center(
                          child: Text('Failed to load breakdown'),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Badges
                  savingsCount.when(
                    data: (count) => totalSavings.when(
                      data: (total) => BadgesGrid(
                        totalSavings: total,
                        savingsCount: count,
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
