import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/services/deal_search_service.dart';
import 'package:perkify/features/deals/widgets/deal_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DealSearchScreen extends ConsumerStatefulWidget {
  const DealSearchScreen({super.key});

  @override
  ConsumerState<DealSearchScreen> createState() => _DealSearchScreenState();
}

class _DealSearchScreenState extends ConsumerState<DealSearchScreen> {
  final _searchController = TextEditingController();
  List<Deal> _results = [];
  List<String> _recentSearches = [];
  bool _searching = false;
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _loadRecentSearches();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _recentSearches =
          prefs.getStringList('recent_deal_searches') ?? [];
    });
  }

  Future<void> _saveSearch(String query) async {
    final prefs = await SharedPreferences.getInstance();
    _recentSearches.remove(query);
    _recentSearches.insert(0, query);
    if (_recentSearches.length > 10) {
      _recentSearches = _recentSearches.take(10).toList();
    }
    await prefs.setStringList('recent_deal_searches', _recentSearches);
  }

  Future<void> _search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    setState(() => _searching = true);

    final searchService = ref.read(dealSearchServiceProvider);
    final results = await searchService.search(trimmed);

    await _saveSearch(trimmed);

    if (mounted) {
      setState(() {
        _results = results;
        _searching = false;
        _hasSearched = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search deals... e.g. shoes, pizza, travel',
            border: InputBorder.none,
          ),
          onSubmitted: _search,
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_rounded),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _results.clear();
                  _hasSearched = false;
                });
              },
            ),
        ],
      ),
      body: _searching
          ? const Center(child: CircularProgressIndicator())
          : _hasSearched
              ? _buildResults(theme)
              : _buildRecentSearches(theme),
    );
  }

  Widget _buildResults(ThemeData theme) {
    if (_results.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No deals found',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try a different search term',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            '${_results.length} deal${_results.length == 1 ? '' : 's'} found',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: _results.length,
            itemBuilder: (context, index) {
              final deal = _results[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: DealCard(
                  deal: deal,
                  onTap: () {
                    if (deal.id != null) {
                      context.push('/deals/deal/${deal.id}');
                    }
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRecentSearches(ThemeData theme) {
    if (_recentSearches.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_rounded,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'Search for deals',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try "shoes", "pizza", or "travel deals"',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Text(
            'Recent Searches',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        ..._recentSearches.map((query) => ListTile(
          leading: const Icon(Icons.history_rounded),
          title: Text(query),
          onTap: () {
            _searchController.text = query;
            _search(query);
          },
          trailing: IconButton(
            icon: const Icon(Icons.close_rounded, size: 18),
            onPressed: () async {
              setState(() => _recentSearches.remove(query));
              final prefs = await SharedPreferences.getInstance();
              await prefs.setStringList(
                'recent_deal_searches',
                _recentSearches,
              );
            },
          ),
        )),
      ],
    );
  }
}
