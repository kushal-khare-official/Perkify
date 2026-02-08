import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/repositories/sms_repository.dart';
import 'package:perkify/data/services/contact_service.dart';
import 'package:perkify/features/messages/widgets/message_filter_chip.dart';
import 'package:perkify/features/messages/widgets/sms_tile.dart';

/// Manages the message filter state.
class _MessageFilterNotifier extends Notifier<MessageFilter> {
  @override
  MessageFilter build() => MessageFilter.personal;

  void set(MessageFilter filter) => state = filter;
}

final _messageFilterProvider =
    NotifierProvider<_MessageFilterNotifier, MessageFilter>(
  _MessageFilterNotifier.new,
);

/// Holds messages + a pre-resolved map of sender → contact name.
typedef _MessagesWithContacts = ({
  List<SmsMessage> messages,
  Map<String, String> contactNames,
});

final _messagesProvider = FutureProvider<_MessagesWithContacts>((ref) async {
  final filter = ref.watch(_messageFilterProvider);
  final repo = ref.watch(smsRepositoryProvider);
  final contactService = ref.watch(contactServiceProvider);

  final messages = await switch (filter) {
    MessageFilter.personal => repo.getPersonalMessages(limit: 100),
    MessageFilter.all => repo.getAllMessages(limit: 100),
  };

  // Batch-resolve unique sender numbers to contact names.
  final uniqueSenders = messages.map((m) => m.sender).toSet().toList();
  final contactNames = await contactService.resolveAll(uniqueSenders);

  return (messages: messages, contactNames: contactNames);
});

class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final filter = ref.watch(_messageFilterProvider);
    final messagesAsync = ref.watch(_messagesProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text('Messages', style: theme.textTheme.headlineMedium),
            ),
            const SizedBox(height: 12),
            // Filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MessageFilterChip(
                selected: filter,
                onChanged: (newFilter) {
                  ref.read(_messageFilterProvider.notifier).set(newFilter);
                },
              ),
            ),
            const SizedBox(height: 12),
            // Messages list
            Expanded(
              child: messagesAsync.when(
                data: (data) {
                  final messages = data.messages;
                  final contactNames = data.contactNames;
                  if (messages.isEmpty) {
                    return _buildEmpty(theme, filter);
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.read(contactServiceProvider).clearCache();
                      ref.invalidate(_messagesProvider);
                    },
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                      itemCount: messages.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        return SmsTile(
                          message: msg,
                          contactName: contactNames[msg.sender],
                          onTap: () {
                            if (msg.id != null) {
                              context.push('/messages/detail/${msg.id}');
                            }
                          },
                          onArchive: () async {
                            if (msg.id != null) {
                              await ref
                                  .read(smsRepositoryProvider)
                                  .archive(msg.id!);
                              ref.invalidate(_messagesProvider);
                            }
                          },
                          onDelete: () async {
                            if (msg.id != null) {
                              await ref
                                  .read(smsRepositoryProvider)
                                  .deleteMessage(msg.id!);
                              ref.invalidate(_messagesProvider);
                            }
                          },
                        )
                            .animate()
                            .fadeIn(
                              delay: (index * 30).ms,
                              duration: 300.ms,
                            );
                      },
                    ),
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (_, _) =>
                    const Center(child: Text('Failed to load messages')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(ThemeData theme, MessageFilter filter) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 64,
              color: theme.colorScheme.primary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              filter == MessageFilter.personal
                  ? 'No personal messages'
                  : 'No messages yet',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Set Perkify as your default SMS app\nto see messages here',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
