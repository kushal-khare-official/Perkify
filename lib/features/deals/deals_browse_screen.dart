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
              Text('Deals', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 16),
              // Search bar
              SearchAnchor(
                builder: (context, controller) {
                  return SearchBar(
                    controller: controller,
                    hintText: 'Search deals by brand or keyword',
                    leading: const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(Icons.search_rounded),
                    ),
                    onTap: () => controller.openView(),
                    onChanged: (_) => controller.openView(),
                  );
                },
                suggestionsBuilder: (context, controller) {
                  // Search will be connected to deal repository
                  return [
                    ListTile(
                      leading: const Icon(Icons.search_rounded),
                      title: Text('Search for "${controller.text}"'),
                    ),
                  ];
                },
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
