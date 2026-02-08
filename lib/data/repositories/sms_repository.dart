import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/data/database/app_database.dart';
import 'package:perkify/data/database/sms_dao.dart';
import 'package:perkify/data/models/sms_message.dart';

class SmsRepository {
  final SmsDao _dao;

  SmsRepository(this._dao);

  Future<int> addMessage(SmsMessage message) => _dao.insert(message);
  Future<void> addMessages(List<SmsMessage> messages) =>
      _dao.insertAll(messages);

  Future<List<SmsMessage>> getPersonalMessages({
    int limit = 100,
    int offset = 0,
  }) =>
      _dao.getPersonalMessages(limit: limit, offset: offset);

  Future<List<SmsMessage>> getAllMessages({
    int limit = 100,
    int offset = 0,
  }) =>
      _dao.getNonArchivedMessages(limit: limit, offset: offset);

  Future<SmsMessage?> getById(int id) => _dao.getById(id);
  Future<void> markAsRead(int id) => _dao.markAsRead(id);
  Future<void> archive(int id) => _dao.archive(id);
  Future<void> deleteMessage(int id) => _dao.delete(id);
  Future<void> deleteMultiple(List<int> ids) => _dao.deleteMultiple(ids);
  Future<int> getUnreadCount() => _dao.getUnreadCount();
  Future<bool> messageExists(String sender, String body, int timestamp) =>
      _dao.exists(sender, body, timestamp);
  Future<void> updateMessage(SmsMessage message) => _dao.update(message);

  // ── Conversations ──────────────────────────────────────────────────
  Future<List<ConversationSummary>> getConversations({int limit = 100}) =>
      _dao.getConversations(limit: limit);

  Future<List<SmsMessage>> getConversationMessages(
    String sender, {
    int limit = 200,
  }) =>
      _dao.getConversationMessages(sender, limit: limit);

  Future<void> markConversationAsRead(String sender) =>
      _dao.markConversationAsRead(sender);

  Future<void> deleteConversation(String sender) =>
      _dao.deleteConversation(sender);

  // ── Search ─────────────────────────────────────────────────────────
  Future<List<SmsMessage>> searchMessages(String query, {int limit = 50}) =>
      _dao.searchMessages(query, limit: limit);

  // ── Delivery Status ────────────────────────────────────────────────
  Future<void> updateDeliveryStatus(int id, DeliveryStatus status) =>
      _dao.updateDeliveryStatus(id, status.index);
}

final smsDaoProvider = Provider<SmsDao>((ref) {
  return SmsDao(ref.watch(appDatabaseProvider));
});

final smsRepositoryProvider = Provider<SmsRepository>((ref) {
  return SmsRepository(ref.watch(smsDaoProvider));
});
