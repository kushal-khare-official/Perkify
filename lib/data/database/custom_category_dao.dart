import 'package:perkify/data/database/app_database.dart';
import 'package:perkify/data/models/custom_category.dart';

class CustomCategoryDao {
  final AppDatabase _db;

  CustomCategoryDao(this._db);

  Future<int> insert(CustomCategory category) async {
    final db = await _db.database;
    return db.insert('custom_categories', category.toMap());
  }

  Future<List<CustomCategory>> getAll() async {
    final db = await _db.database;
    final maps = await db.query('custom_categories', orderBy: 'name ASC');
    return maps.map(CustomCategory.fromMap).toList();
  }

  Future<CustomCategory?> getById(int id) async {
    final db = await _db.database;
    final maps = await db.query(
      'custom_categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return CustomCategory.fromMap(maps.first);
  }

  Future<int> update(CustomCategory category) async {
    final db = await _db.database;
    return db.update(
      'custom_categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('custom_categories', where: 'id = ?', whereArgs: [id]);
  }
}
