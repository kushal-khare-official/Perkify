import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Raw SMS data from the Android platform.
class RawSms {
  final String sender;
  final String body;
  final int timestamp;
  final int? id;
  final bool isRead;
  final int type; // 1 = inbox, 2 = sent

  const RawSms({
    required this.sender,
    required this.body,
    required this.timestamp,
    this.id,
    this.isRead = false,
    this.type = 1,
  });

  factory RawSms.fromJson(Map<String, dynamic> json) {
    return RawSms(
      sender: json['sender'] as String? ?? '',
      body: json['body'] as String? ?? '',
      timestamp: (json['timestamp'] as num?)?.toInt() ?? 0,
      id: (json['id'] as num?)?.toInt(),
      isRead: json['isRead'] == true,
      type: (json['type'] as num?)?.toInt() ?? 1,
    );
  }
}

/// A device contact entry.
class DeviceContact {
  final String name;
  final String number;
  final String? photoUri;
  final int contactId;

  const DeviceContact({
    required this.name,
    required this.number,
    this.photoUri,
    required this.contactId,
  });

  factory DeviceContact.fromJson(Map<String, dynamic> json) {
    return DeviceContact(
      name: json['name'] as String? ?? '',
      number: json['number'] as String? ?? '',
      photoUri: json['photoUri'] as String?,
      contactId: (json['contactId'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Flutter ↔ Android MethodChannel bridge for SMS operations.
class SmsPlatformService {
  static const _channel = MethodChannel('com.perkify/sms');

  /// Check if Perkify is the default SMS app.
  Future<bool> isDefaultSmsApp() async {
    try {
      final result = await _channel.invokeMethod<bool>('isDefaultSms');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Request the user to set Perkify as default SMS app.
  Future<void> requestDefaultSmsApp() async {
    try {
      await _channel.invokeMethod('requestDefaultSms');
    } on PlatformException {
      // User may have declined
    }
  }

  /// Read existing SMS from the device.
  Future<List<RawSms>> getExistingSms({
    int limit = 200,
    int sinceTimestamp = 0,
  }) async {
    try {
      final result = await _channel.invokeMethod<String>(
        'getExistingSms',
        {'limit': limit, 'sinceTimestamp': sinceTimestamp},
      );
      if (result == null) return [];
      final list = jsonDecode(result) as List;
      return list
          .map((e) => RawSms.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PlatformException {
      return [];
    }
  }

  /// Request runtime permissions for READ_CONTACTS and POST_NOTIFICATIONS.
  Future<void> requestAppPermissions() async {
    try {
      await _channel.invokeMethod('requestAppPermissions');
    } catch (_) {
      // Best-effort; permissions may be denied.
    }
  }

  /// Check if READ_CONTACTS permission is granted.
  Future<bool> hasContactsPermission() async {
    try {
      final result =
          await _channel.invokeMethod<bool>('hasContactsPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Get new SMS messages that arrived since the last poll.
  Future<List<RawSms>> getPendingMessages() async {
    try {
      final result = await _channel.invokeMethod<String>('getPendingMessages');
      if (result == null) return [];
      final list = jsonDecode(result) as List;
      return list
          .map((e) => RawSms.fromJson(e as Map<String, dynamic>))
          .toList();
    } on PlatformException {
      return [];
    }
  }

  /// Send an SMS message.
  Future<bool> sendSms({
    required String address,
    required String body,
    int messageId = 0,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'sendSms',
        {'address': address, 'body': body, 'messageId': messageId},
      );
      return result ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Get all device contacts (name, number, photo URI).
  Future<List<DeviceContact>> getContacts() async {
    try {
      final result = await _channel.invokeMethod<String>('getContacts');
      if (result == null) return [];
      final list = jsonDecode(result) as List;
      return list
          .map((e) => DeviceContact.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Get delivery status for a sent message.
  /// Returns -1 if no report yet, or a DeliveryStatus index.
  Future<int> getDeliveryStatus(int messageId) async {
    try {
      final result = await _channel.invokeMethod<int>(
        'getDeliveryStatus',
        {'messageId': messageId},
      );
      return result ?? -1;
    } catch (_) {
      return -1;
    }
  }
}

/// Global provider for the SMS platform service.
final smsPlatformServiceProvider = Provider<SmsPlatformService>((ref) {
  return SmsPlatformService();
});
