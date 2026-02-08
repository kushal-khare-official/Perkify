import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/data/database/app_database.dart';
import 'package:perkify/data/database/deal_dao.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/models/savings_record.dart';

class DealRepository {
  final DealDao _dao;

  DealRepository(this._dao);

  // ── Deals ───────────────────────────────────────────────────────────
  Future<int> addDeal(Deal deal) => _dao.insertDeal(deal);

  Future<List<Deal>> getActiveDeals() => _dao.getActiveDeals();

  Future<List<Deal>> getDealsByCategory(DealCategory category) =>
      _dao.getDealsByCategory(category);

  Future<List<Deal>> getExpiringSoonDeals({int hoursAhead = 48}) =>
      _dao.getExpiringSoonDeals(hoursAhead: hoursAhead);

  Future<List<Deal>> getRecentDeals({int limit = 10}) =>
      _dao.getRecentDeals(limit: limit);

  Future<Deal?> getDealById(int id) => _dao.getDealById(id);

  Future<void> markAsUsed(int dealId, double savedAmount) async {
    await _dao.markAsUsed(dealId, savedAmount);
    // Also record savings
    final deal = await _dao.getDealById(dealId);
    if (deal != null) {
      await _dao.insertSavings(
        SavingsRecord(
          dealId: dealId,
          amount: savedAmount,
          category: deal.category,
          brand: deal.brand,
          savedAt: DateTime.now(),
        ),
      );
    }
  }

  Future<void> markAsExpired(int dealId) => _dao.markAsExpired(dealId);

  Future<void> autoExpireDeals() => _dao.autoExpireDeals();

  Future<int> getActiveDealCountByCategory(DealCategory category) =>
      _dao.getActiveDealCountByCategory(category);

  Future<void> dismissDeal(int dealId) => _dao.deleteDeal(dealId);

  /// Get top deals ranked by value score.
  Future<List<Deal>> getTopDeals({int limit = 10}) async {
    final deals = await _dao.getActiveDeals();
    deals.sort((a, b) => b.valueScore.compareTo(a.valueScore));
    return deals.take(limit).toList();
  }

  /// Get the best deal in a category.
  Future<Deal?> getBestDealInCategory(DealCategory category) async {
    final deals = await _dao.getDealsByCategory(category);
    if (deals.isEmpty) return null;
    deals.sort((a, b) => b.valueScore.compareTo(a.valueScore));
    return deals.first;
  }

  // ── Savings ─────────────────────────────────────────────────────────
  Future<double> getTotalSavings() => _dao.getTotalSavings();

  Future<double> getMonthlySavings(int year, int month) =>
      _dao.getMonthlySavings(year, month);

  Future<Map<DealCategory, double>> getSavingsByCategory() =>
      _dao.getSavingsByCategory();

  Future<List<SavingsRecord>> getAllSavings() => _dao.getAllSavings();

  Future<int> getSavingsCount() => _dao.getSavingsCount();
}

final dealDaoProvider = Provider<DealDao>((ref) {
  return DealDao(ref.watch(appDatabaseProvider));
});

final dealRepositoryProvider = Provider<DealRepository>((ref) {
  return DealRepository(ref.watch(dealDaoProvider));
});
