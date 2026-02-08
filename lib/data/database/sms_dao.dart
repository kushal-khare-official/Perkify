import 'package:perkify/data/database/app_database.dart';
import 'package:perkify/data/models/sms_message.dart';

class SmsDao {
  final AppDatabase _db;

  SmsDao(this._db);

  Future<int> insert(SmsMessage message) async {
    final db = await _db.database;
    return db.insert('messages', message.toMap());
  }

  Future<void> insertAll(List<SmsMessage> messages) async {
    final db = await _db.database;
    final batch = db.batch();
    for (final msg in messages) {
      batch.insert('messages', msg.toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<List<SmsMessage>> getAll({int limit = 100, int offset = 0}) async {
    final db = await _db.database;
    final maps = await db.query(
      'messages',
      orderBy: 'receivedAt DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map(SmsMessage.fromMap).toList();
  }

  /// Returns messages that are truly personal: classified as [MessageType.personal]
  /// **and** the sender looks like a phone number (not a corporate shortcode).
  ///
  /// Corporate senders contain letters (e.g. `VM-AMZN`, `HDFCBK`).
  /// We use SQLite's `GLOB` to exclude senders that contain any letter.
  Future<List<SmsMessage>> getPersonalMessages({
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await _db.database;
    final maps = await db.rawQuery(
      '''
      SELECT * FROM messages
      WHERE isArchived = 0
        AND sender NOT GLOB '*[a-zA-Z]*'
      ORDER BY receivedAt DESC
      LIMIT ? OFFSET ?
      ''',
      [limit, offset],
    );
    return maps.map(SmsMessage.fromMap).toList();
  }

  Future<List<SmsMessage>> getNonArchivedMessages({
    int limit = 100,
    int offset = 0,
  }) async {
    final db = await _db.database;
    final maps = await db.query(
      'messages',
      where: 'isArchived = 0',
      orderBy: 'receivedAt DESC',
      limit: limit,
      offset: offset,
    );
    return maps.map(SmsMessage.fromMap).toList();
  }

  Future<SmsMessage?> getById(int id) async {
    final db = await _db.database;
    final maps = await db.query('messages', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return SmsMessage.fromMap(maps.first);
  }

  Future<int> update(SmsMessage message) async {
    final db = await _db.database;
    return db.update(
      'messages',
      message.toMap(),
      where: 'id = ?',
      whereArgs: [message.id],
    );
  }

  Future<int> markAsRead(int id) async {
    final db = await _db.database;
    return db.update(
      'messages',
      {'isRead': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> archive(int id) async {
    final db = await _db.database;
    return db.update(
      'messages',
      {'isArchived': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _db.database;
    return db.delete('messages', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getUnreadCount() async {
    final db = await _db.database;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) as count FROM messages
      WHERE isRead = 0
        AND isArchived = 0
        AND sender NOT GLOB '*[a-zA-Z]*'
      ''',
    );
    return result.first['count'] as int? ?? 0;
  }

  /// Check if a message with the same sender, body, and timestamp already exists.
  Future<bool> exists(String sender, String body, int timestamp) async {
    final db = await _db.database;
    final result = await db.query(
      'messages',
      where: 'sender = ? AND body = ? AND receivedAt = ?',
      whereArgs: [sender, body, timestamp],
      limit: 1,
    );
    return result.isNotEmpty;
  }
}
