import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/data/models/transaction.dart';
import 'package:perkify/data/repositories/transaction_repository.dart';

/// Total spending this month.
final monthlySpendProvider = FutureProvider<double>((ref) async {
  final now = DateTime.now();
  return ref
      .watch(transactionRepositoryProvider)
      .getMonthlySpend(now.year, now.month);
});

/// Total spending last month (for comparison).
final lastMonthSpendProvider = FutureProvider<double>((ref) async {
  final now = DateTime.now();
  final lastMonth = DateTime(now.year, now.month - 1);
  return ref
      .watch(transactionRepositoryProvider)
      .getMonthlySpend(lastMonth.year, lastMonth.month);
});

/// Total income this month.
final monthlyIncomeProvider = FutureProvider<double>((ref) async {
  final now = DateTime.now();
  return ref
      .watch(transactionRepositoryProvider)
      .getMonthlyIncome(now.year, now.month);
});

/// Total investment this month.
final monthlyInvestmentProvider = FutureProvider<double>((ref) async {
  final now = DateTime.now();
  return ref
      .watch(transactionRepositoryProvider)
      .getMonthlyInvestment(now.year, now.month);
});

/// Spend by category for current month.
final spendByCategoryProvider =
    FutureProvider<Map<SpendCategory, double>>((ref) async {
  final now = DateTime.now();
  return ref
      .watch(transactionRepositoryProvider)
      .getSpendByCategory(now.year, now.month);
});

/// Recent transactions (last 50).
final recentTransactionsProvider =
    FutureProvider<List<FinancialTransaction>>((ref) async {
  return ref
      .watch(transactionRepositoryProvider)
      .getRecentTransactions(limit: 50);
});

/// Top merchants this month.
final topMerchantsProvider =
    FutureProvider<List<MapEntry<String, double>>>((ref) async {
  final now = DateTime.now();
  return ref
      .watch(transactionRepositoryProvider)
      .getTopMerchants(now.year, now.month);
});

/// Monthly spend trend for the current year (12 months).
final monthlySpendTrendProvider = FutureProvider<List<double>>((ref) async {
  final now = DateTime.now();
  return ref
      .watch(transactionRepositoryProvider)
      .getMonthlySpendTrend(now.year);
});
