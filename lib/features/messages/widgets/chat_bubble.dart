import 'package:flutter/material.dart';
import 'package:perkify/data/models/sms_message.dart';

class ChatBubble extends StatelessWidget {
  const ChatBubble({
    super.key,
    required this.message,
    this.onLongPress,
    this.selected = false,
  });

  final SmsMessage message;
  final VoidCallback? onLongPress;
  final bool selected;

  bool get _isSent => message.direction == MessageDirection.outgoing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Align(
      alignment: _isSent ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          margin: EdgeInsets.only(
            left: _isSent ? 64 : 8,
            right: _isSent ? 8 : 64,
            top: 3,
            bottom: 3,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? theme.colorScheme.primaryContainer.withValues(alpha: 0.5)
                : _isSent
                    ? theme.colorScheme.primary.withValues(alpha: 0.12)
                    : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(_isSent ? 16 : 4),
              bottomRight: Radius.circular(_isSent ? 4 : 16),
            ),
          ),
          child: Column(
            crossAxisAlignment:
                _isSent ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              // MMS media preview
              if (message.mediaUri != null && message.mediaUri!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 160,
                      width: double.infinity,
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.image_rounded, size: 48),
                    ),
                  ),
                ),
              // Message text
              if (message.body.isNotEmpty)
                Text(
                  message.body,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              const SizedBox(height: 4),
              // Time + delivery status
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _formatTime(message.receivedAt),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.4),
                      fontSize: 10,
                    ),
                  ),
                  if (_isSent) ...[
                    const SizedBox(width: 4),
                    _buildDeliveryIcon(theme),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeliveryIcon(ThemeData theme) {
    final (icon, color) = switch (message.deliveryStatus) {
      DeliveryStatus.pending => (
        Icons.access_time_rounded,
        theme.colorScheme.onSurface.withValues(alpha: 0.4),
      ),
      DeliveryStatus.sent => (
        Icons.check_rounded,
        theme.colorScheme.onSurface.withValues(alpha: 0.5),
      ),
      DeliveryStatus.delivered => (
        Icons.done_all_rounded,
        theme.colorScheme.primary,
      ),
      DeliveryStatus.failed => (
        Icons.error_outline_rounded,
        theme.colorScheme.error,
      ),
      _ => (
        Icons.check_rounded,
        theme.colorScheme.onSurface.withValues(alpha: 0.3),
      ),
    };
    return Icon(icon, size: 14, color: color);
  }

  String _formatTime(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
