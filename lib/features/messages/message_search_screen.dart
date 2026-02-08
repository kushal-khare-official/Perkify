import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/repositories/sms_repository.dart';
import 'package:perkify/data/services/contact_service.dart';

class MessageSearchScreen extends ConsumerStatefulWidget {
  const MessageSearchScreen({super.key});

  @override
  ConsumerState<MessageSearchScreen> createState() =>
      _MessageSearchScreenState();
}

class _MessageSearchScreenState extends ConsumerState<MessageSearchScreen> {
  final _searchController = TextEditingController();
  List<SmsMessage> _results = [];
  Map<String, String> _contactNames = {};
  bool _searching = false;
  String _lastQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty || trimmed == _lastQuery) return;
    _lastQuery = trimmed;

    setState(() => _searching = true);

    final repo = ref.read(smsRepositoryProvider);
    final contactService = ref.read(contactServiceProvider);

    final results = await repo.searchMessages(trimmed, limit: 50);
    final senders = results.map((m) => m.sender).toSet().toList();
    final names = await contactService.resolveAll(senders);

    if (mounted) {
      setState(() {
        _results = results;
        _contactNames = names;
        _searching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Search messages...',
            border: InputBorder.none,
          ),
          onChanged: (v) {
            if (v.length >= 2) {
              _search(v);
            }
          },
          onSubmitted: _search,
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear_rounded),
              onPressed: () {
                _searchController.clear();
                setState(() {
                  _results.clear();
                  _lastQuery = '';
                });
              },
            ),
        ],
      ),
      body: _searching
          ? const Center(child: CircularProgressIndicator())
          : _results.isEmpty
              ? Center(
                  child: Text(
                    _lastQuery.isEmpty
                        ? 'Search across all your messages'
                        : 'No results found',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface
                          .withValues(alpha: 0.5),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: _results.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final msg = _results[index];
                    final displayName =
                        _contactNames[msg.sender] ?? msg.sender;

                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primaryContainer
                            .withValues(alpha: 0.5),
                        child: Text(
                          displayName.isNotEmpty
                              ? displayName[0].toUpperCase()
                              : '?',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      title: Text(
                        displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: _highlightText(
                        msg.body,
                        _lastQuery,
                        theme,
                      ),
                      trailing: Text(
                        _formatDate(msg.receivedAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.4),
                        ),
                      ),
                      onTap: () {
                        context.push(
                          '/messages/conversation/${Uri.encodeComponent(msg.sender)}',
                        );
                      },
                    );
                  },
                ),
    );
  }

  Widget _highlightText(String text, String query, ThemeData theme) {
    if (query.isEmpty) {
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall,
      );
    }

    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    final idx = lowerText.indexOf(lowerQuery);

    if (idx < 0) {
      return Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall,
      );
    }

    // Show context around the match
    final start = (idx - 20).clamp(0, text.length);
    final end = (idx + query.length + 40).clamp(0, text.length);
    final snippet = text.substring(start, end);
    final matchStart = idx - start;
    final matchEnd = matchStart + query.length;

    return RichText(
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      text: TextSpan(
        style: theme.textTheme.bodySmall,
        children: [
          if (start > 0) const TextSpan(text: '...'),
          TextSpan(text: snippet.substring(0, matchStart)),
          TextSpan(
            text: snippet.substring(matchStart, matchEnd),
            style: TextStyle(
              backgroundColor:
                  theme.colorScheme.primary.withValues(alpha: 0.2),
              fontWeight: FontWeight.w600,
            ),
          ),
          TextSpan(text: snippet.substring(matchEnd)),
          if (end < text.length) const TextSpan(text: '...'),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
