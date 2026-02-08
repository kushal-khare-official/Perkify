import 'package:perkify/data/database/app_database.dart';

/// Stores user corrections: merchant -> preferred category.
/// Used by the AI agent to learn from reclassifications.
class CategoryOverride {
  final int? id;
  final String merchant;
  final int? categoryIndex; // Built-in SpendCategory index
  final int? customCategoryId; // Custom category FK

  const CategoryOverride({
    this.id,
    required this.merchant,
    this.categoryIndex,
    this.customCategoryId,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'merchant': merchant,
      'categoryIndex': categoryIndex,
      'customCategoryId': customCategoryId,
    };
  }

  factory CategoryOverride.fromMap(Map<String, dynamic> map) {
    return CategoryOverride(
      id: map['id'] as int?,
      merchant: map['merchant'] as String? ?? '',
      categoryIndex: map['categoryIndex'] as int?,
      customCategoryId: map['customCategoryId'] as int?,
    );
  }
}

class CategoryOverrideDao {
  final AppDatabase _db;

  CategoryOverrideDao(this._db);

  /// Insert or replace an override for a merchant.
  Future<void> upsert({
    required String merchant,
    int? categoryIndex,
    int? customCategoryId,
  }) async {
    final db = await _db.database;
    await db.rawInsert(
      '''
      INSERT OR REPLACE INTO category_overrides (merchant, categoryIndex, customCategoryId)
      VALUES (?, ?, ?)
      ''',
      [merchant, categoryIndex, customCategoryId],
    );
  }

  /// Get the override for a specific merchant (case-insensitive).
  Future<CategoryOverride?> getOverride(String merchant) async {
    final db = await _db.database;
    final maps = await db.query(
      'category_overrides',
      where: 'LOWER(merchant) = LOWER(?)',
      whereArgs: [merchant],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return CategoryOverride.fromMap(maps.first);
  }

  /// Get all overrides as a map of lowercase merchant -> override.
  Future<Map<String, CategoryOverride>> getAllAsMap() async {
    final db = await _db.database;
    final maps = await db.query('category_overrides');
    final result = <String, CategoryOverride>{};
    for (final map in maps) {
      final o = CategoryOverride.fromMap(map);
      result[o.merchant.toLowerCase()] = o;
    }
    return result;
  }

  /// Get all overrides.
  Future<List<CategoryOverride>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('category_overrides', orderBy: 'merchant ASC');
    return maps.map(CategoryOverride.fromMap).toList();
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('category_overrides', where: 'id = ?', whereArgs: [id]);
  }
}
