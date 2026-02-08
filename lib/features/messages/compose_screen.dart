import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/repositories/sms_repository.dart';
import 'package:perkify/data/services/sms_platform_service.dart';

class ComposeScreen extends ConsumerStatefulWidget {
  const ComposeScreen({super.key, this.initialBody});

  final String? initialBody;

  @override
  ConsumerState<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends ConsumerState<ComposeScreen> {
  final _recipientController = TextEditingController();
  final _bodyController = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialBody != null) {
      _bodyController.text = widget.initialBody!;
    }
  }

  @override
  void dispose() {
    _recipientController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final address = _recipientController.text.trim();
    final body = _bodyController.text.trim();
    if (address.isEmpty || body.isEmpty) return;

    setState(() => _sending = true);

    // Save to DB
    final repo = ref.read(smsRepositoryProvider);
    final message = SmsMessage(
      sender: address,
      body: body,
      receivedAt: DateTime.now(),
      isRead: true,
      type: MessageType.personal,
      direction: MessageDirection.outgoing,
      deliveryStatus: DeliveryStatus.pending,
    );
    final msgId = await repo.addMessage(message);

    // Send via native
    final smsService = ref.read(smsPlatformServiceProvider);
    final sent = await smsService.sendSms(
      address: address,
      body: body,
      messageId: msgId,
    );

    final newStatus = sent ? DeliveryStatus.sent : DeliveryStatus.failed;
    await repo.updateDeliveryStatus(msgId, newStatus);

    if (mounted) {
      setState(() => _sending = false);
      if (sent) {
        context.pop();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send message')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('New Message'),
        actions: [
          TextButton.icon(
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send_rounded),
            label: const Text('Send'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Recipient field
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Text('To: ', style: theme.textTheme.bodyLarge),
                Expanded(
                  child: TextField(
                    controller: _recipientController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: 'Phone number',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.contacts_rounded),
                  onPressed: () async {
                    final result = await context.push<String>(
                      '/messages/contacts',
                    );
                    if (result != null && result.isNotEmpty) {
                      _recipientController.text = result;
                    }
                  },
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Message body
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _bodyController,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Type your message...',
                  border: InputBorder.none,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
