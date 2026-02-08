import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Resolves phone numbers to saved contact display names via native Android
/// [ContactsContract.PhoneLookup].
///
/// Results are cached in-memory so repeated lookups for the same number are
/// free after the first resolution.
class ContactService {
  static const _channel = MethodChannel('com.perkify/sms');

  /// In-memory cache: phone number → display name (or `null` if not a contact).
  final Map<String, String?> _cache = {};

  /// Resolve a batch of phone numbers in one platform-channel call.
  ///
  /// Returns a map of `number → contactName` **only** for numbers that matched
  /// a saved contact. Numbers without a match are not included in the result.
  Future<Map<String, String>> resolveAll(List<String> numbers) async {
    // Filter to numbers we haven't resolved yet.
    final uncached =
        numbers.where((n) => !_cache.containsKey(n)).toSet().toList();

    if (uncached.isNotEmpty) {
      try {
        final result = await _channel.invokeMethod<String>(
          'resolveContactNames',
          {'numbers': uncached},
        );
        if (result != null) {
          final map = jsonDecode(result) as Map<String, dynamic>;
          for (final entry in map.entries) {
            _cache[entry.key] = entry.value as String;
          }
        }
        // Mark numbers that didn't match any contact so we don't re-query.
        for (final number in uncached) {
          _cache.putIfAbsent(number, () => null);
        }
      } catch (_) {
        // Graceful fallback — catch ALL exceptions (PlatformException,
        // MissingPluginException, SecurityException, etc.) so the
        // message list still loads even if contact resolution fails.
      }
    }

    return {
      for (final n in numbers)
        if (_cache[n] != null) n: _cache[n]!,
    };
  }

  /// Get the display name for a single sender.
  ///
  /// Returns the contact name if resolved, otherwise the raw [sender] string.
  Future<String> displayName(String sender) async {
    if (_cache.containsKey(sender)) {
      return _cache[sender] ?? sender;
    }
    await resolveAll([sender]);
    return _cache[sender] ?? sender;
  }

  /// Synchronous lookup from cache only — returns `null` if not yet resolved.
  String? cachedName(String sender) => _cache[sender];

  /// Clear the cache (e.g. if the user updates contacts and wants a refresh).
  void clearCache() => _cache.clear();
}

/// Global singleton provider for the contact service.
final contactServiceProvider = Provider<ContactService>((ref) {
  return ContactService();
});
