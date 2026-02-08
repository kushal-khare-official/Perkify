import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/data/database/app_database.dart';
import 'package:perkify/data/database/category_override_dao.dart';
import 'package:perkify/data/database/custom_category_dao.dart';
import 'package:perkify/data/database/transaction_dao.dart';
import 'package:perkify/data/models/custom_category.dart';
import 'package:perkify/data/models/transaction.dart';

class TransactionRepository {
  final TransactionDao _dao;

  TransactionRepository(this._dao);

  Future<int> addTransaction(FinancialTransaction txn) => _dao.insert(txn);

  Future<List<FinancialTransaction>> getRecentTransactions({
    int limit = 50,
  }) =>
      _dao.getAll(limit: limit);

  Future<List<FinancialTransaction>> getTransactionsByDateRange(
    DateTime start,
    DateTime end,
  ) =>
      _dao.getByDateRange(start, end);

  Future<double> getMonthlySpend(int year, int month) => _dao.getTotalSpend(
    start: DateTime(year, month),
    end: DateTime(year, month + 1),
  );

  Future<double> getMonthlyIncome(int year, int month) => _dao.getTotalIncome(
    start: DateTime(year, month),
    end: DateTime(year, month + 1),
  );

  Future<double> getMonthlyInvestment(int year, int month) =>
      _dao.getTotalInvestment(
        start: DateTime(year, month),
        end: DateTime(year, month + 1),
      );

  Future<Map<SpendCategory, double>> getSpendByCategory(
    int year,
    int month,
  ) =>
      _dao.getSpendByCategory(
        start: DateTime(year, month),
        end: DateTime(year, month + 1),
      );

  Future<List<MapEntry<String, double>>> getTopMerchants(
    int year,
    int month, {
    int limit = 5,
  }) =>
      _dao.getTopMerchants(
        start: DateTime(year, month),
        end: DateTime(year, month + 1),
        limit: limit,
      );

  Future<List<double>> getMonthlySpendTrend(int year) =>
      _dao.getMonthlySpendTrend(year: year);

  Future<bool> existsForSms(int smsId) => _dao.existsForSms(smsId);

  // ── Category reclassification ──────────────────────────────────────

  Future<void> updateCategory(
    int txnId, {
    SpendCategory? builtIn,
    int? customCategoryId,
  }) =>
      _dao.updateCategory(txnId,
          builtIn: builtIn, customCategoryId: customCategoryId);

  // ── Refund detection ───────────────────────────────────────────────

  Future<FinancialTransaction?> findMatchingDebit(
    double amount,
    DateTime around, {
    int windowDays = 30,
  }) =>
      _dao.findMatchingDebit(amount, around, windowDays: windowDays);

  Future<void> markAsRefund(int txnId) => _dao.markAsRefund(txnId);
}

// ── Providers ──────────────────────────────────────────────────────

final transactionDaoProvider = Provider<TransactionDao>((ref) {
  return TransactionDao(ref.watch(appDatabaseProvider));
});

final transactionRepositoryProvider = Provider<TransactionRepository>((ref) {
  return TransactionRepository(ref.watch(transactionDaoProvider));
});

final customCategoryDaoProvider = Provider<CustomCategoryDao>((ref) {
  return CustomCategoryDao(ref.watch(appDatabaseProvider));
});

final categoryOverrideDaoProvider = Provider<CategoryOverrideDao>((ref) {
  return CategoryOverrideDao(ref.watch(appDatabaseProvider));
});

// ── Custom categories provider ─────────────────────────────────────

final customCategoriesProvider =
    FutureProvider<List<CustomCategory>>((ref) async {
  return ref.watch(customCategoryDaoProvider).getAll();
});

// ── Category overrides as map (for AI agent) ───────────────────────

final categoryOverridesMapProvider =
    FutureProvider<Map<String, CategoryOverride>>((ref) async {
  return ref.watch(categoryOverrideDaoProvider).getAllAsMap();
});
