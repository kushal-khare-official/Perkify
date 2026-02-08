import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:perkify/data/models/deal.dart';

class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (response) {
        // Handle notification tap - can navigate to deal detail
      },
    );

    _initialized = true;
  }

  /// Schedule expiry reminder notifications for a deal.
  Future<void> scheduleDealExpiryReminders(Deal deal) async {
    if (deal.expiryDate == null || deal.id == null) return;

    final now = DateTime.now();
    final expiry = deal.expiryDate!;

    // 24h before expiry
    final reminder24h = expiry.subtract(const Duration(hours: 24));
    if (reminder24h.isAfter(now)) {
      await _scheduleNotification(
        id: deal.id! * 2,
        title: 'Deal expiring soon!',
        body:
            '${deal.brand} ${deal.discountDisplay} expires in 24 hours. Don\'t miss out!',
        scheduledDate: reminder24h,
      );
    }

    // 1h before expiry
    final reminder1h = expiry.subtract(const Duration(hours: 1));
    if (reminder1h.isAfter(now)) {
      await _scheduleNotification(
        id: deal.id! * 2 + 1,
        title: 'Last chance!',
        body: '${deal.brand} ${deal.discountDisplay} expires in 1 hour!',
        scheduledDate: reminder1h,
      );
    }
  }

  /// Cancel notifications for a deal (when used or dismissed).
  Future<void> cancelDealReminders(int dealId) async {
    await _plugin.cancel(id: dealId * 2);
    await _plugin.cancel(id: dealId * 2 + 1);
  }

  Future<void> _scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'deal_expiry',
      'Deal Expiry Reminders',
      channelDescription: 'Notifications when deals are about to expire',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Show an immediate notification for a new personal message.
  Future<void> showPersonalMessageNotification({
    required int messageId,
    required String sender,
    required String body,
    String? contactName,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'personal_messages',
      'Personal Messages',
      channelDescription: 'Notifications for incoming personal SMS messages',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      id: messageId,
      title: contactName ?? sender,
      body: body,
      notificationDetails: details,
    );
  }

  /// Show an immediate notification (e.g., new deal found).
  Future<void> showNewDealNotification(Deal deal) async {
    const androidDetails = AndroidNotificationDetails(
      'new_deals',
      'New Deals',
      channelDescription: 'Notifications when new deals are found',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
      icon: '@mipmap/ic_launcher',
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      id: deal.id ?? DateTime.now().millisecondsSinceEpoch,
      title: 'New deal found!',
      body:
          '${deal.brand} ${deal.discountDisplay}${deal.couponCode != null ? ' - Code: ${deal.couponCode}' : ''}',
      notificationDetails: details,
    );
  }
}

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});
