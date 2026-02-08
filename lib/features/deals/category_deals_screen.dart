import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/repositories/deal_repository.dart';
import 'package:perkify/features/deals/widgets/best_deal_banner.dart';
import 'package:perkify/features/deals/widgets/deal_card.dart';
import 'package:perkify/features/deals/widgets/deal_filter_bar.dart';

final _categoryDealsProvider =
    FutureProvider.family<List<Deal>, int>((ref, categoryIndex) async {
  final category = DealCategory.values[categoryIndex];
  return ref.watch(dealRepositoryProvider).getDealsByCategory(category);
});

class CategoryDealsScreen extends ConsumerStatefulWidget {
  const CategoryDealsScreen({super.key, required this.categoryIndex});

  final int categoryIndex;

  @override
  ConsumerState<CategoryDealsScreen> createState() =>
      _CategoryDealsScreenState();
}

class _CategoryDealsScreenState extends ConsumerState<CategoryDealsScreen> {
  DealSortOption _sortOption = DealSortOption.discountHighest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = DealCategory.values[widget.categoryIndex];
    final dealsAsync = ref.watch(_categoryDealsProvider(widget.categoryIndex));

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with category color strip
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    category.color.withValues(alpha: 0.15),
                    Colors.transparent,
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => context.pop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      Icon(category.icon, color: category.color, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        category.label,
                        style: theme.textTheme.titleLarge,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: DealFilterBar(
                      selected: _sortOption,
                      onChanged: (option) {
                        setState(() => _sortOption = option);
                      },
                    ),
                  ),
                ],
              ),
            ),
            // Deals list
            Expanded(
              child: dealsAsync.when(
                data: (deals) {
                  final sorted = _sortDeals(deals);
                  if (sorted.isEmpty) {
                    return _buildEmpty(theme, category);
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                    itemCount: sorted.length + (sorted.isNotEmpty ? 1 : 0),
                    itemBuilder: (context, index) {
                      // Best deal banner at top
                      if (index == 0 && sorted.isNotEmpty) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: BestDealBanner(
                            deal: sorted.first,
                            onTap: () {
                              if (sorted.first.id != null) {
                                context.push(
                                  '/deals/deal/${sorted.first.id}',
                                );
                              }
                            },
                          ),
                        ).animate().fadeIn(duration: 400.ms);
                      }
                      final deal = sorted[index - 1];
                      // Skip the first deal since it's shown in the banner
                      if (index == 1) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DealCard(
                          deal: deal,
                          onTap: () {
                            if (deal.id != null) {
                              context.push('/deals/deal/${deal.id}');
                            }
                          },
                        )
                            .animate()
                            .fadeIn(
                              delay: (index * 50).ms,
                              duration: 400.ms,
                            )
                            .slideY(begin: 0.05, end: 0, duration: 400.ms),
                      );
                    },
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (_, _) =>
                    const Center(child: Text('Failed to load deals')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Deal> _sortDeals(List<Deal> deals) {
    final sorted = List<Deal>.from(deals);
    switch (_sortOption) {
      case DealSortOption.discountHighest:
        sorted.sort((a, b) => b.valueScore.compareTo(a.valueScore));
      case DealSortOption.expiringSoonest:
        sorted.sort((a, b) {
          if (a.expiryDate == null && b.expiryDate == null) return 0;
          if (a.expiryDate == null) return 1;
          if (b.expiryDate == null) return -1;
          return a.expiryDate!.compareTo(b.expiryDate!);
        });
      case DealSortOption.brandAZ:
        sorted.sort(
          (a, b) => a.brand.toLowerCase().compareTo(b.brand.toLowerCase()),
        );
      case DealSortOption.newest:
        sorted.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return sorted;
  }

  Widget _buildEmpty(ThemeData theme, DealCategory category) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              category.icon,
              size: 64,
              color: category.color.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No ${category.label} deals right now',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We\'ll find them for you!',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
