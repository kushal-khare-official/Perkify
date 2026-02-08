import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/database/sms_dao.dart';
import 'package:perkify/data/repositories/sms_repository.dart';
import 'package:perkify/data/services/contact_service.dart';
import 'package:perkify/features/messages/widgets/conversation_tile.dart';
import 'package:perkify/features/messages/widgets/message_filter_chip.dart';
import 'package:perkify/ml/sms_ai_agent.dart';

typedef _ConversationsData = ({
  List<ConversationSummary> conversations,
  Map<String, String> contactNames,
});

final _conversationsProvider =
    FutureProvider<_ConversationsData>((ref) async {
  final repo = ref.watch(smsRepositoryProvider);
  final contactService = ref.watch(contactServiceProvider);
  final conversations = await repo.getConversations(limit: 200);
  final senders = conversations.map((c) => c.sender).toSet().toList();
  final contactNames = await contactService.resolveAll(senders);
  return (conversations: conversations, contactNames: contactNames);
});

/// Manages the conversation filter state.
class _ConversationFilterNotifier extends Notifier<MessageFilter> {
  @override
  MessageFilter build() => MessageFilter.personal;

  void set(MessageFilter filter) => state = filter;
}

final _conversationFilterProvider =
    NotifierProvider<_ConversationFilterNotifier, MessageFilter>(
  _ConversationFilterNotifier.new,
);

class ConversationsScreen extends ConsumerWidget {
  const ConversationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final data = ref.watch(_conversationsProvider);
    final filter = ref.watch(_conversationFilterProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Messages',
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.search_rounded),
                    onPressed: () => context.push('/messages/search'),
                  ),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () => context.push('/settings'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Filter chips
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MessageFilterChip(
                selected: filter,
                onChanged: (newFilter) {
                  ref.read(_conversationFilterProvider.notifier).set(newFilter);
                },
              ),
            ),
            const SizedBox(height: 8),
            // Conversations list
            Expanded(
              child: data.when(
                data: (d) {
                  final allConversations = d.conversations;
                  final contactNames = d.contactNames;

                  // Apply filter
                  final conversations = filter == MessageFilter.personal
                      ? allConversations
                          .where((c) =>
                              !SmsAiAgent.isCorporateSender(c.sender))
                          .toList()
                      : allConversations;

                  if (conversations.isEmpty) {
                    return _buildEmptyState(context, filter);
                  }
                  return RefreshIndicator(
                    onRefresh: () async {
                      ref.read(contactServiceProvider).clearCache();
                      ref.invalidate(_conversationsProvider);
                    },
                    child: ListView.builder(
                      padding: const EdgeInsets.only(bottom: 100),
                      itemCount: conversations.length,
                      itemBuilder: (context, index) {
                        final conv = conversations[index];
                        return ConversationTile(
                          conversation: conv,
                          contactName: contactNames[conv.sender],
                          onTap: () async {
                            await context.push(
                              '/messages/conversation/${Uri.encodeComponent(conv.sender)}',
                            );
                            // Refresh list so unread badge disappears
                            ref.invalidate(_conversationsProvider);
                          },
                        );
                      },
                    ),
                  );
                },
                loading: () =>
                    const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(
                  child: Text('Error: $e'),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'conversations_fab',
        onPressed: () => context.push('/messages/compose'),
        child: const Icon(Icons.edit_rounded),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, MessageFilter filter) {
    final theme = Theme.of(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 64,
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            filter == MessageFilter.personal
                ? 'No personal conversations'
                : 'No conversations yet',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            filter == MessageFilter.personal
                ? 'Messages from personal contacts will appear here'
                : 'Your SMS conversations will appear here',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}
