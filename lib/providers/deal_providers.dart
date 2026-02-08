import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/repositories/deal_repository.dart';

/// Active deals (not used, not expired).
final activeDealsProvider = FutureProvider<List<Deal>>((ref) async {
  return ref.watch(dealRepositoryProvider).getActiveDeals();
});

/// Top deals ranked by value.
final topDealsProvider = FutureProvider<List<Deal>>((ref) async {
  return ref.watch(dealRepositoryProvider).getTopDeals(limit: 10);
});

/// Deals expiring within 48h.
final expiringSoonDealsProvider = FutureProvider<List<Deal>>((ref) async {
  return ref.watch(dealRepositoryProvider).getExpiringSoonDeals(hoursAhead: 48);
});

/// Recently found deals.
final recentDealsProvider = FutureProvider<List<Deal>>((ref) async {
  return ref.watch(dealRepositoryProvider).getRecentDeals(limit: 10);
});

/// Total savings this month.
final monthlySavingsProvider = FutureProvider<double>((ref) async {
  final now = DateTime.now();
  return ref
      .watch(dealRepositoryProvider)
      .getMonthlySavings(now.year, now.month);
});

/// Total lifetime savings.
final totalSavingsProvider = FutureProvider<double>((ref) async {
  return ref.watch(dealRepositoryProvider).getTotalSavings();
});
