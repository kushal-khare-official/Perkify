import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/data/database/app_database.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/models/savings_record.dart';

class DealDao {
  final AppDatabase _db;

  DealDao(this._db);

  // ── Deals ───────────────────────────────────────────────────────────
  Future<int> insertDeal(Deal deal) async {
    final db = await _db.database;
    return db.insert('deals', deal.toMap());
  }

  Future<List<Deal>> getAllDeals() async {
    final db = await _db.database;
    final maps = await db.query('deals', orderBy: 'createdAt DESC');
    return maps.map(Deal.fromMap).toList();
  }

  Future<List<Deal>> getActiveDeals() async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final maps = await db.query(
      'deals',
      where: 'isUsed = 0 AND isExpired = 0 AND (expiryDate IS NULL OR expiryDate > ?)',
      whereArgs: [now],
      orderBy: 'createdAt DESC',
    );
    return maps.map(Deal.fromMap).toList();
  }

  Future<List<Deal>> getDealsByCategory(DealCategory category) async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final maps = await db.query(
      'deals',
      where:
          'category = ? AND isUsed = 0 AND isExpired = 0 AND (expiryDate IS NULL OR expiryDate > ?)',
      whereArgs: [category.index, now],
      orderBy: 'createdAt DESC',
    );
    return maps.map(Deal.fromMap).toList();
  }

  Future<List<Deal>> getExpiringSoonDeals({int hoursAhead = 48}) async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final cutoff =
        DateTime.now()
            .add(Duration(hours: hoursAhead))
            .millisecondsSinceEpoch;
    final maps = await db.query(
      'deals',
      where:
          'isUsed = 0 AND isExpired = 0 AND expiryDate IS NOT NULL AND expiryDate > ? AND expiryDate <= ?',
      whereArgs: [now, cutoff],
      orderBy: 'expiryDate ASC',
    );
    return maps.map(Deal.fromMap).toList();
  }

  Future<List<Deal>> getRecentDeals({int limit = 10}) async {
    final db = await _db.database;
    final maps = await db.query(
      'deals',
      where: 'isUsed = 0 AND isExpired = 0',
      orderBy: 'createdAt DESC',
      limit: limit,
    );
    return maps.map(Deal.fromMap).toList();
  }

  Future<Deal?> getDealById(int id) async {
    final db = await _db.database;
    final maps = await db.query('deals', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Deal.fromMap(maps.first);
  }

  Future<int> updateDeal(Deal deal) async {
    final db = await _db.database;
    return db.update(
      'deals',
      deal.toMap(),
      where: 'id = ?',
      whereArgs: [deal.id],
    );
  }

  Future<int> markAsUsed(int dealId, double savedAmount) async {
    final db = await _db.database;
    return db.update(
      'deals',
      {'isUsed': 1, 'savedAmount': savedAmount},
      where: 'id = ?',
      whereArgs: [dealId],
    );
  }

  Future<int> markAsExpired(int dealId) async {
    final db = await _db.database;
    return db.update(
      'deals',
      {'isExpired': 1},
      where: 'id = ?',
      whereArgs: [dealId],
    );
  }

  Future<void> autoExpireDeals() async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.update(
      'deals',
      {'isExpired': 1},
      where: 'isUsed = 0 AND isExpired = 0 AND expiryDate IS NOT NULL AND expiryDate < ?',
      whereArgs: [now],
    );
  }

  Future<int> getActiveDealCountByCategory(DealCategory category) async {
    final db = await _db.database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM deals WHERE category = ? AND isUsed = 0 AND isExpired = 0 AND (expiryDate IS NULL OR expiryDate > ?)',
      [category.index, now],
    );
    return result.first['count'] as int? ?? 0;
  }

  Future<int> deleteDeal(int id) async {
    final db = await _db.database;
    return db.delete('deals', where: 'id = ?', whereArgs: [id]);
  }

  // ── Savings ─────────────────────────────────────────────────────────
  Future<int> insertSavings(SavingsRecord record) async {
    final db = await _db.database;
    return db.insert('savings', record.toMap());
  }

  Future<List<SavingsRecord>> getAllSavings() async {
    final db = await _db.database;
    final maps = await db.query('savings', orderBy: 'savedAt DESC');
    return maps.map(SavingsRecord.fromMap).toList();
  }

  Future<double> getTotalSavings() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM savings',
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<double> getMonthlySavings(int year, int month) async {
    final start = DateTime(year, month).millisecondsSinceEpoch;
    final end = DateTime(year, month + 1).millisecondsSinceEpoch;
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COALESCE(SUM(amount), 0) as total FROM savings WHERE savedAt >= ? AND savedAt < ?',
      [start, end],
    );
    return (result.first['total'] as num?)?.toDouble() ?? 0;
  }

  Future<Map<DealCategory, double>> getSavingsByCategory() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT category, COALESCE(SUM(amount), 0) as total FROM savings GROUP BY category',
    );
    final map = <DealCategory, double>{};
    for (final row in result) {
      final catIndex = (row['category'] as int?) ?? 7;
      map[DealCategory.values[catIndex]] =
          (row['total'] as num?)?.toDouble() ?? 0;
    }
    return map;
  }

  Future<int> getSavingsCount() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM savings',
    );
    return result.first['count'] as int? ?? 0;
  }
}
