import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  /// Format a date for display (e.g., "15 Jan 2026").
  static String formatDate(DateTime date) {
    return DateFormat('d MMM yyyy').format(date);
  }

  /// Relative time string (e.g., "2 hours ago", "Yesterday").
  static String timeAgo(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('d MMM').format(date);
  }

  /// Countdown string for expiry (e.g., "2h 15m left", "Expires tomorrow").
  static String expiryCountdown(DateTime? expiryDate) {
    if (expiryDate == null) return 'No expiry';

    final now = DateTime.now();
    final diff = expiryDate.difference(now);

    if (diff.isNegative) return 'Expired';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m left';
    if (diff.inHours < 24) {
      final h = diff.inHours;
      final m = diff.inMinutes % 60;
      return '${h}h ${m}m left';
    }
    if (diff.inDays == 1) return 'Expires tomorrow';
    if (diff.inDays < 7) return 'Expires in ${diff.inDays} days';
    return 'Expires ${DateFormat('d MMM').format(expiryDate)}';
  }

  /// Returns true if the deal expires within the given hours.
  static bool isExpiringSoon(DateTime? expiryDate, {int hours = 48}) {
    if (expiryDate == null) return false;
    final diff = expiryDate.difference(DateTime.now());
    return diff.inHours >= 0 && diff.inHours <= hours;
  }

  /// Returns true if expiry is less than 24 hours away (urgent).
  static bool isUrgent(DateTime? expiryDate) {
    return isExpiringSoon(expiryDate, hours: 24);
  }
}
