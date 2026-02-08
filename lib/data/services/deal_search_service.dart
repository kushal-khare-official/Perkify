import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/repositories/deal_repository.dart';

/// AI-powered deal search service.
///
/// Takes a natural language query (e.g. "shoes", "best food deals"),
/// extracts intent via AI or keyword matching, queries the database
/// with relevant filters, and sorts by discount value.
class DealSearchService {
  final DealRepository _dealRepo;

  DealSearchService(this._dealRepo);

  /// Search deals using a natural language query.
  Future<List<Deal>> search(String query) async {
    if (query.trim().isEmpty) return [];

    // Extract search intent (categories, brands, keywords)
    final intent = _extractSearchIntent(query);

    // Get all active deals
    final allDeals = await _dealRepo.getActiveDeals();

    // Filter and score each deal
    final scored = <_ScoredDeal>[];
    for (final deal in allDeals) {
      final score = _scoreDeal(deal, intent);
      if (score > 0) {
        scored.add(_ScoredDeal(deal: deal, relevance: score));
      }
    }

    // Sort by relevance first, then by discount value
    scored.sort((a, b) {
      final cmp = b.relevance.compareTo(a.relevance);
      if (cmp != 0) return cmp;
      return b.deal.valueScore.compareTo(a.deal.valueScore);
    });

    return scored.map((s) => s.deal).toList();
  }

  /// Extract search intent from a natural language query.
  _SearchIntent _extractSearchIntent(String query) {
    final lower = query.toLowerCase().trim();
    final words = lower.split(RegExp(r'\s+'));

    final matchedCategories = <DealCategory>{};
    final matchedBrands = <String>{};
    final keywords = <String>{};

    // Match categories
    for (final cat in DealCategory.values) {
      if (lower.contains(cat.label.toLowerCase())) {
        matchedCategories.add(cat);
      }
    }
    for (final entry in _categorySearchTerms.entries) {
      for (final term in entry.value) {
        if (lower.contains(term)) {
          matchedCategories.add(entry.key);
        }
      }
    }

    // Match brand names
    for (final entry in _brandSearchTerms.entries) {
      for (final term in entry.value) {
        if (lower.contains(term)) {
          matchedBrands.add(entry.key);
        }
      }
    }

    // Expand keywords with synonyms
    for (final word in words) {
      keywords.add(word);
      if (_synonyms.containsKey(word)) {
        keywords.addAll(_synonyms[word]!);
      }
    }

    return _SearchIntent(
      categories: matchedCategories,
      brands: matchedBrands,
      keywords: keywords,
    );
  }

  double _scoreDeal(Deal deal, _SearchIntent intent) {
    double score = 0;

    // Category match
    if (intent.categories.contains(deal.category)) {
      score += 30;
    }

    // Brand match
    final dealBrand = deal.brand.toLowerCase();
    for (final brand in intent.brands) {
      if (dealBrand.contains(brand.toLowerCase())) {
        score += 40;
        break;
      }
    }

    // Keyword match in brand + description
    final searchText =
        '${deal.brand} ${deal.description ?? ''} ${deal.category.label}'
            .toLowerCase();
    for (final keyword in intent.keywords) {
      if (keyword.length >= 3 && searchText.contains(keyword)) {
        score += 10;
      }
    }

    // Bonus for higher discount
    if (score > 0) {
      if (deal.discountPercent != null && deal.discountPercent! > 0) {
        score += deal.discountPercent! * 0.5;
      }
      if (deal.discountAmount != null && deal.discountAmount! > 0) {
        score += (deal.discountAmount! / 100).clamp(0, 20);
      }
    }

    return score;
  }

  static const _categorySearchTerms = <DealCategory, List<String>>{
    DealCategory.shopping: [
      'shoes', 'sneakers', 'footwear', 'clothing', 'clothes', 'fashion',
      'dress', 'shirt', 'jeans', 'jacket', 'accessory', 'watch', 'bag',
      'jewellery', 'jewelry', 'cosmetics', 'beauty', 'skincare', 'makeup',
    ],
    DealCategory.food: [
      'food', 'restaurant', 'pizza', 'burger', 'biryani', 'coffee',
      'cafe', 'dining', 'lunch', 'dinner', 'breakfast', 'snack',
      'grocery', 'groceries', 'dessert', 'cake',
    ],
    DealCategory.travel: [
      'flight', 'hotel', 'travel', 'trip', 'holiday', 'vacation',
      'train', 'bus', 'cab', 'taxi', 'booking', 'resort',
    ],
    DealCategory.entertainment: [
      'movie', 'film', 'cinema', 'concert', 'event', 'show',
      'streaming', 'music', 'game', 'gaming',
    ],
    DealCategory.health: [
      'medicine', 'pharmacy', 'gym', 'fitness', 'yoga', 'wellness',
      'supplement', 'protein', 'vitamin',
    ],
    DealCategory.finance: [
      'credit card', 'loan', 'insurance', 'invest', 'mutual fund',
      'cashback', 'bank',
    ],
    DealCategory.electronics: [
      'phone', 'mobile', 'laptop', 'tablet', 'headphone', 'earbuds',
      'tv', 'television', 'camera', 'smartwatch', 'gadget', 'tech',
    ],
  };

  static const _brandSearchTerms = <String, List<String>>{
    'Amazon': ['amazon'],
    'Flipkart': ['flipkart'],
    'Myntra': ['myntra'],
    'Ajio': ['ajio'],
    'Nike': ['nike'],
    'Adidas': ['adidas'],
    'Puma': ['puma'],
    'Swiggy': ['swiggy'],
    'Zomato': ['zomato'],
    'MakeMyTrip': ['makemytrip', 'mmt'],
    'Netflix': ['netflix'],
    'Uber': ['uber'],
    'Ola': ['ola'],
    'Nykaa': ['nykaa'],
  };

  static const _synonyms = <String, List<String>>{
    'shoes': ['footwear', 'sneakers', 'sandals', 'boots'],
    'food': ['restaurant', 'dining', 'eat', 'meal'],
    'travel': ['flight', 'hotel', 'trip', 'holiday'],
    'clothes': ['clothing', 'fashion', 'apparel', 'wear'],
    'phone': ['mobile', 'smartphone'],
    'movie': ['film', 'cinema'],
  };
}

class _SearchIntent {
  final Set<DealCategory> categories;
  final Set<String> brands;
  final Set<String> keywords;

  const _SearchIntent({
    required this.categories,
    required this.brands,
    required this.keywords,
  });
}

class _ScoredDeal {
  final Deal deal;
  final double relevance;

  const _ScoredDeal({required this.deal, required this.relevance});
}

final dealSearchServiceProvider = Provider<DealSearchService>((ref) {
  return DealSearchService(ref.watch(dealRepositoryProvider));
});
