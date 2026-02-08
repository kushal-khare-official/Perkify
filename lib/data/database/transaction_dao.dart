import 'package:perkify/data/database/app_database.dart';
import 'package:perkify/data/models/transaction.dart';

class TransactionDao {
  final AppDatabase _db;

  TransactionDao(this._db);

  Future<int> insert(FinancialTransaction txn) async {
    final db = await _db.database;
    return db.insert('transactions', txn.toMap());
  }

  Future<List<FinancialTransaction>> getAll({
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await _db.database;
    final maps = await db.query(
      'transactions',
      orderBy: 'date DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map(FinancialTransaction.fromMap).toList();
  }

  Future<List<FinancialTransaction>> getByDateRange(
    DateTime start,
    DateTime end, {
    int limit = 500,
  }) async {
    final db = await _db.database;
    final maps = await db.query(
      'transactions',
      where: 'date >= ? AND date < ?',
      whereArgs: [
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
      orderBy: 'date DESC',
      limit: limit,
    );
    return maps.map(FinancialTransaction.fromMap).toList();
  }

  // Category indices (must match SpendCategory enum order)
  static const _transfersIndex = 7;
  static const _investmentsIndex = 9;
  static const _creditCardBillIndex = 11;
  static const _investmentWithdrawalIndex = 12;

  Future<double> getTotalSpend({
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await _db.database;

    // Regular spend: exclude transfers, investments, and credit card bills
    final regularResult = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) as total FROM transactions
      WHERE transactionType = 0 AND isRefund = 0
        AND category NOT IN (?, ?, ?)
        AND date >= ? AND date < ?
      ''',
      [
        _transfersIndex,
        _investmentsIndex,
        _creditCardBillIndex,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
    );
    final regularSpend = (regularResult.first['total'] as num?)?.toDouble() ?? 0;

    // Credit card bills from NEXT month are attributed to THIS month's spend
    final nextMonthStart = DateTime(end.year, end.month, 1);
    final nextMonthEnd = DateTime(end.year, end.month + 1, 1);
    final ccBillResult = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) as total FROM transactions
      WHERE transactionType = 0 AND isRefund = 0
        AND category = ?
        AND date >= ? AND date < ?
      ''',
      [
        _creditCardBillIndex,
        nextMonthStart.millisecondsSinceEpoch,
        nextMonthEnd.millisecondsSinceEpoch,
      ],
    );
    final ccBillSpend = (ccBillResult.first['total'] as num?)?.toDouble() ?? 0;

    return regularSpend + ccBillSpend;
  }

  Future<double> getTotalIncome({
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await _db.database;
    // Exclude transfers and investment withdrawals from income
    final result = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) as total FROM transactions
      WHERE transactionType = 1 AND isRefund = 0
        AND category != ? AND category != ?
        AND date >= ? AND date < ?
      ''',
      [
        _transfersIndex,
        _investmentWithdrawalIndex,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<double> getTotalInvestment({
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await _db.database;
    // Investment inflows:
    // 1. Transactions with transactionType = investment (2)
    // 2. Debit transactions with category = investments (mutual fund purchases, etc.)
    final inflowResult = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) as total FROM transactions
      WHERE isRefund = 0
        AND (transactionType = 2 OR (transactionType = 0 AND category = ?))
        AND date >= ? AND date < ?
      ''',
      [_investmentsIndex, start.millisecondsSinceEpoch, end.millisecondsSinceEpoch],
    );
    final inflow = (inflowResult.first['total'] as num?)?.toDouble() ?? 0;

    // Investment withdrawals (type = credit, category = investmentWithdrawal)
    final outflowResult = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) as total FROM transactions
      WHERE transactionType = 1 AND isRefund = 0
        AND category = ?
        AND date >= ? AND date < ?
      ''',
      [
        _investmentWithdrawalIndex,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
    );
    final outflow = (outflowResult.first['total'] as num?)?.toDouble() ?? 0;

    return inflow - outflow;
  }

  Future<Map<SpendCategory, double>> getSpendByCategory({
    required DateTime start,
    required DateTime end,
  }) async {
    final db = await _db.database;
    // Exclude transfers, investments, and credit card bills from category breakdown
    final result = await db.rawQuery(
      '''
      SELECT category, COALESCE(SUM(amount), 0) as total
      FROM transactions
      WHERE transactionType = 0 AND isRefund = 0
        AND category NOT IN (?, ?, ?)
        AND date >= ? AND date < ?
      GROUP BY category
      ORDER BY total DESC
      ''',
      [
        _transfersIndex,
        _investmentsIndex,
        _creditCardBillIndex,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
      ],
    );
    final map = <SpendCategory, double>{};
    for (final row in result) {
      final catIndex = (row['category'] as int?) ?? 13; // 13 = other
      if (catIndex < SpendCategory.values.length) {
        map[SpendCategory.values[catIndex]] =
            (row['total'] as num?)?.toDouble() ?? 0;
      }
    }

    // Add credit card bills from next month attributed to this month
    final nextMonthStart = DateTime(end.year, end.month, 1);
    final nextMonthEnd = DateTime(end.year, end.month + 1, 1);
    final ccBillResult = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(amount), 0) as total FROM transactions
      WHERE transactionType = 0 AND isRefund = 0
        AND category = ?
        AND date >= ? AND date < ?
      ''',
      [
        _creditCardBillIndex,
        nextMonthStart.millisecondsSinceEpoch,
        nextMonthEnd.millisecondsSinceEpoch,
      ],
    );
    final ccBillTotal = (ccBillResult.first['total'] as num?)?.toDouble() ?? 0;
    if (ccBillTotal > 0) {
      map[SpendCategory.creditCardBill] = ccBillTotal;
    }

    return map;
  }

  Future<List<MapEntry<String, double>>> getTopMerchants({
    required DateTime start,
    required DateTime end,
    int limit = 5,
  }) async {
    final db = await _db.database;
    // Exclude transfers, investments, and credit card bills from top merchants
    final result = await db.rawQuery(
      '''
      SELECT merchant, COALESCE(SUM(amount), 0) as total
      FROM transactions
      WHERE transactionType = 0 AND isRefund = 0
        AND category NOT IN (?, ?, ?)
        AND date >= ? AND date < ?
      GROUP BY merchant
      ORDER BY total DESC
      LIMIT ?
      ''',
      [
        _transfersIndex,
        _investmentsIndex,
        _creditCardBillIndex,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
        limit,
      ],
    );
    return result.map((row) {
      return MapEntry(
        row['merchant'] as String? ?? 'Unknown',
        (row['total'] as num?)?.toDouble() ?? 0,
      );
    }).toList();
  }

  // ── Category reclassification ──────────────────────────────────────

  /// Update the category of a transaction (built-in or custom).
  Future<void> updateCategory(
    int txnId, {
    SpendCategory? builtIn,
    int? customCategoryId,
  }) async {
    final db = await _db.database;
    final values = <String, dynamic>{};
    if (builtIn != null) {
      values['category'] = builtIn.index;
      values['customCategoryId'] = null; // clear custom
    } else if (customCategoryId != null) {
      values['customCategoryId'] = customCategoryId;
    }
    if (values.isNotEmpty) {
      await db.update(
        'transactions',
        values,
        where: 'id = ?',
        whereArgs: [txnId],
      );
    }
  }

  // ── Refund detection ───────────────────────────────────────────────

  /// Find a matching unrefunded debit with the same amount within a time window.
  Future<FinancialTransaction?> findMatchingDebit(
    double amount,
    DateTime around, {
    int windowDays = 30,
  }) async {
    final db = await _db.database;
    final windowStart =
        around.subtract(Duration(days: windowDays)).millisecondsSinceEpoch;
    final windowEnd =
        around.add(Duration(days: windowDays)).millisecondsSinceEpoch;
    final maps = await db.query(
      'transactions',
      where:
          'transactionType = 0 AND isRefund = 0 AND amount = ? AND date >= ? AND date <= ?',
      whereArgs: [amount, windowStart, windowEnd],
      orderBy: 'date DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return FinancialTransaction.fromMap(maps.first);
  }

  /// Mark a transaction as a refund.
  Future<void> markAsRefund(int txnId) async {
    final db = await _db.database;
    await db.update(
      'transactions',
      {'isRefund': 1},
      where: 'id = ?',
      whereArgs: [txnId],
    );
  }

  Future<List<double>> getMonthlySpendTrend({
    required int year,
    int months = 12,
  }) async {
    final totals = <double>[];
    for (int m = 1; m <= months; m++) {
      final start = DateTime(year, m);
      final end = DateTime(year, m + 1);
      totals.add(await getTotalSpend(start: start, end: end));
    }
    return totals;
  }

  Future<int> getTransactionCount() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM transactions',
    );
    return result.first['count'] as int? ?? 0;
  }

  Future<bool> existsForSms(int smsId) async {
    final db = await _db.database;
    final result = await db.query(
      'transactions',
      where: 'smsId = ?',
      whereArgs: [smsId],
      limit: 1,
    );
    return result.isNotEmpty;
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }
}
