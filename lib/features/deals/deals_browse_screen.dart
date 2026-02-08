import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/data/repositories/deal_repository.dart';
import 'package:perkify/features/deals/widgets/category_card.dart';

/// Provider to get deal counts for all categories.
final _categoryCountsProvider =
    FutureProvider<Map<DealCategory, int>>((ref) async {
  final repo = ref.watch(dealRepositoryProvider);
  final counts = <DealCategory, int>{};
  for (final cat in DealCategory.values) {
    counts[cat] = await repo.getActiveDealCountByCategory(cat);
  }
  return counts;
});

class DealsBrowseScreen extends ConsumerWidget {
  const DealsBrowseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categoryCounts = ref.watch(_categoryCountsProvider);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 88,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Deals',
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
              // Search bar — taps through to full search screen
              GestureDetector(
                onTap: () => context.push('/deals/search'),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search_rounded,
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.4),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Search deals... e.g. shoes, pizza, travel',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.4),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              // Category grid
              Expanded(
                child: categoryCounts.when(
                  data: (counts) => GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 1.1,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: DealCategory.values.length,
                    itemBuilder: (context, index) {
                      final cat = DealCategory.values[index];
                      return CategoryCard(
                        category: cat,
                        dealCount: counts[cat] ?? 0,
                        onTap: () {
                          context.push('/deals/category/${cat.index}');
                        },
                      )
                          .animate()
                          .fadeIn(delay: (index * 50).ms, duration: 400.ms)
                          .scale(
                            begin: const Offset(0.9, 0.9),
                            end: const Offset(1, 1),
                            duration: 400.ms,
                          );
                    },
                  ),
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (_, _) => const Center(
                    child: Text('Failed to load categories'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
