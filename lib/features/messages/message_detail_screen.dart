import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/core/utils/date_utils.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/repositories/deal_repository.dart';
import 'package:perkify/data/repositories/sms_repository.dart';
import 'package:perkify/data/services/contact_service.dart';
import 'package:perkify/features/deals/widgets/deal_card.dart';

class MessageDetailScreen extends ConsumerWidget {
  const MessageDetailScreen({super.key, required this.messageId});

  final int messageId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder(
          future: _loadMessageWithContact(ref),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final (message, displayName) = snapshot.data!;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Back button
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(height: 8),

                  // Sender (contact name if saved, otherwise raw number)
                  Text(
                    displayName,
                    style: theme.textTheme.headlineMedium,
                  ),
                  // Show the raw number beneath the contact name
                  if (displayName != message.sender) ...[
                    const SizedBox(height: 2),
                    Text(
                      message.sender,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    AppDateUtils.formatDate(message.receivedAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Message body
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        message.body,
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ),

                  // If deal is associated, show deal card
                  if (message.dealId != null) ...[
                    const SizedBox(height: 24),
                    Text(
                      'Extracted Deal',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    FutureBuilder(
                      future: ref
                          .read(dealRepositoryProvider)
                          .getDealById(message.dealId!),
                      builder: (context, dealSnap) {
                        if (!dealSnap.hasData || dealSnap.data == null) {
                          return const SizedBox.shrink();
                        }
                        return DealCard(
                          deal: dealSnap.data!,
                          onTap: () {
                            context.push(
                              '/deals/deal/${dealSnap.data!.id}',
                            );
                          },
                        );
                      },
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<(SmsMessage, String)> _loadMessageWithContact(WidgetRef ref) async {
    final repo = ref.read(smsRepositoryProvider);
    final contactService = ref.read(contactServiceProvider);
    final message = await repo.getById(messageId);
    if (message != null && !message.isRead) {
      await repo.markAsRead(messageId);
    }
    final msg = message ?? SmsMessage(
      sender: 'Unknown',
      body: 'Message not found',
      receivedAt: DateTime.now(),
    );
    final displayName = await contactService.displayName(msg.sender);
    return (msg, displayName);
  }
}
