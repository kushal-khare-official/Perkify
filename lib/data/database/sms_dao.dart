import 'package:perkify/data/database/app_database.dart';
import 'package:perkify/data/models/sms_message.dart';

/// Represents a conversation (grouped by sender).
class ConversationSummary {
  final String sender;
  final String lastBody;
  final DateTime lastTimestamp;
  final int unreadCount;
  final int messageCount;

  const ConversationSummary({
    required this.sender,
    required this.lastBody,
    required this.lastTimestamp,
    required this.unreadCount,
    required this.messageCount,
  });
}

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

  Future<void> deleteMultiple(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await _db.database;
    final placeholders = ids.map((_) => '?').join(',');
    await db.rawDelete(
      'DELETE FROM messages WHERE id IN ($placeholders)',
      ids,
    );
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

  // ── Conversations ──────────────────────────────────────────────────

  /// Get conversations grouped by sender, with latest message and unread count.
  Future<List<ConversationSummary>> getConversations({
    int limit = 100,
  }) async {
    final db = await _db.database;
    final result = await db.rawQuery(
      '''
      SELECT
        sender,
        body AS lastBody,
        MAX(receivedAt) AS lastTimestamp,
        SUM(CASE WHEN isRead = 0 THEN 1 ELSE 0 END) AS unreadCount,
        COUNT(*) AS messageCount
      FROM messages
      WHERE isArchived = 0
      GROUP BY sender
      ORDER BY lastTimestamp DESC
      LIMIT ?
      ''',
      [limit],
    );
    return result.map((row) {
      return ConversationSummary(
        sender: row['sender'] as String? ?? '',
        lastBody: row['lastBody'] as String? ?? '',
        lastTimestamp: DateTime.fromMillisecondsSinceEpoch(
          (row['lastTimestamp'] as int?) ?? 0,
        ),
        unreadCount: (row['unreadCount'] as int?) ?? 0,
        messageCount: (row['messageCount'] as int?) ?? 0,
      );
    }).toList();
  }

  /// Get all messages in a conversation with a specific sender.
  Future<List<SmsMessage>> getConversationMessages(
    String sender, {
    int limit = 200,
    int offset = 0,
  }) async {
    final db = await _db.database;
    final maps = await db.query(
      'messages',
      where: 'sender = ? AND isArchived = 0',
      whereArgs: [sender],
      orderBy: 'receivedAt ASC',
      limit: limit,
      offset: offset,
    );
    return maps.map(SmsMessage.fromMap).toList();
  }

  /// Mark all messages from a sender as read.
  Future<int> markConversationAsRead(String sender) async {
    final db = await _db.database;
    return db.update(
      'messages',
      {'isRead': 1},
      where: 'sender = ? AND isRead = 0',
      whereArgs: [sender],
    );
  }

  /// Delete entire conversation with a sender.
  Future<int> deleteConversation(String sender) async {
    final db = await _db.database;
    return db.delete('messages', where: 'sender = ?', whereArgs: [sender]);
  }

  // ── Search ─────────────────────────────────────────────────────────

  /// Search messages by body content or sender.
  Future<List<SmsMessage>> searchMessages(
    String query, {
    int limit = 50,
  }) async {
    final db = await _db.database;
    final q = '%$query%';
    final maps = await db.rawQuery(
      '''
      SELECT * FROM messages
      WHERE (body LIKE ? OR sender LIKE ?)
        AND isArchived = 0
      ORDER BY receivedAt DESC
      LIMIT ?
      ''',
      [q, q, limit],
    );
    return maps.map(SmsMessage.fromMap).toList();
  }

  // ── Delivery Status ────────────────────────────────────────────────

  /// Update delivery status for an outgoing message.
  Future<int> updateDeliveryStatus(int id, int status) async {
    final db = await _db.database;
    return db.update(
      'messages',
      {'deliveryStatus': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
