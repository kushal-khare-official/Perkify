import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/repositories/sms_repository.dart';
import 'package:perkify/data/services/contact_service.dart';
import 'package:perkify/data/services/sms_platform_service.dart';
import 'package:perkify/features/messages/widgets/chat_bubble.dart';
import 'package:share_plus/share_plus.dart' show Share;

class ConversationDetailScreen extends ConsumerStatefulWidget {
  const ConversationDetailScreen({super.key, required this.sender});

  final String sender;

  @override
  ConsumerState<ConversationDetailScreen> createState() =>
      _ConversationDetailScreenState();
}

class _ConversationDetailScreenState
    extends ConsumerState<ConversationDetailScreen> {
  final _textController = TextEditingController();
  final _scrollController = ScrollController();
  List<SmsMessage> _messages = [];
  String? _displayName;
  bool _loading = true;
  final Set<int> _selectedIds = {};
  bool _selectMode = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    final repo = ref.read(smsRepositoryProvider);
    final contactService = ref.read(contactServiceProvider);

    final messages =
        await repo.getConversationMessages(widget.sender, limit: 500);
    final name = await contactService.displayName(widget.sender);

    // Mark conversation as read
    await repo.markConversationAsRead(widget.sender);

    if (mounted) {
      setState(() {
        _messages = messages;
        _displayName = name;
        _loading = false;
      });
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();

    // Save to local DB first (optimistic)
    final repo = ref.read(smsRepositoryProvider);
    final message = SmsMessage(
      sender: widget.sender,
      body: text,
      receivedAt: DateTime.now(),
      isRead: true,
      type: MessageType.personal,
      direction: MessageDirection.outgoing,
      deliveryStatus: DeliveryStatus.pending,
    );
    final msgId = await repo.addMessage(message);

    setState(() {
      _messages.add(message.copyWith(id: msgId));
    });
    _scrollToBottom();

    // Send via native
    final smsService = ref.read(smsPlatformServiceProvider);
    final sent = await smsService.sendSms(
      address: widget.sender,
      body: text,
      messageId: msgId,
    );

    // Update status
    final newStatus = sent ? DeliveryStatus.sent : DeliveryStatus.failed;
    await repo.updateDeliveryStatus(msgId, newStatus);

    if (mounted) {
      setState(() {
        final idx = _messages.indexWhere((m) => m.id == msgId);
        if (idx >= 0) {
          _messages[idx] = _messages[idx].copyWith(deliveryStatus: newStatus);
        }
      });
    }
  }

  void _onMessageLongPress(SmsMessage msg) {
    if (msg.id == null) return;
    _showMessageActions(msg);
  }

  void _showMessageActions(SmsMessage msg) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy text'),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: msg.body));
                  Navigator.pop(ctx);
                  _showSnackBar('Message copied');
                },
              ),
              ListTile(
                leading: const Icon(Icons.forward_rounded),
                title: const Text('Forward'),
                onTap: () {
                  Navigator.pop(ctx);
                  context.push('/messages/compose?body=${Uri.encodeComponent(msg.body)}');
                },
              ),
              ListTile(
                leading: const Icon(Icons.share_rounded),
                title: const Text('Share'),
                onTap: () {
                  Navigator.pop(ctx);
                  Share.share(msg.body);
                },
              ),
              ListTile(
                leading: const Icon(Icons.select_all_rounded),
                title: const Text('Select messages'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _selectMode = true;
                    if (msg.id != null) {
                      _selectedIds.add(msg.id!);
                    }
                  });
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_rounded, color: theme.colorScheme.error),
                title: Text('Delete', style: TextStyle(color: theme.colorScheme.error)),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (msg.id != null) {
                    await ref.read(smsRepositoryProvider).deleteMessage(msg.id!);
                    setState(() {
                      _messages.removeWhere((m) => m.id == msg.id);
                    });
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Future<void> _deleteSelected() async {
    if (_selectedIds.isEmpty) return;
    await ref.read(smsRepositoryProvider).deleteMultiple(_selectedIds.toList());
    setState(() {
      _messages.removeWhere((m) => m.id != null && _selectedIds.contains(m.id));
      _selectedIds.clear();
      _selectMode = false;
    });
  }

  void _showSnackBar(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = _displayName ?? widget.sender;

    return Scaffold(
      appBar: AppBar(
        leading: _selectMode
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () {
                  setState(() {
                    _selectMode = false;
                    _selectedIds.clear();
                  });
                },
              )
            : null,
        title: _selectMode
            ? Text('${_selectedIds.length} selected')
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_displayName != null && _displayName != widget.sender)
                    Text(
                      widget.sender,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.5),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
        actions: _selectMode
            ? [
                IconButton(
                  icon: const Icon(Icons.select_all_rounded),
                  onPressed: () {
                    setState(() {
                      if (_selectedIds.length == _messages.length) {
                        _selectedIds.clear();
                      } else {
                        _selectedIds.addAll(
                          _messages
                              .where((m) => m.id != null)
                              .map((m) => m.id!),
                        );
                      }
                    });
                  },
                ),
                IconButton(
                  icon: Icon(
                    Icons.delete_rounded,
                    color: theme.colorScheme.error,
                  ),
                  onPressed: _deleteSelected,
                ),
              ]
            : null,
      ),
      body: Column(
        children: [
          // Messages
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(
                        child: Text(
                          'No messages yet',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.5),
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isSelected = msg.id != null &&
                              _selectedIds.contains(msg.id);
                          return GestureDetector(
                            onTap: _selectMode
                                ? () {
                                    if (msg.id == null) return;
                                    setState(() {
                                      if (_selectedIds.contains(msg.id)) {
                                        _selectedIds.remove(msg.id);
                                        if (_selectedIds.isEmpty) {
                                          _selectMode = false;
                                        }
                                      } else {
                                        _selectedIds.add(msg.id!);
                                      }
                                    });
                                  }
                                : null,
                            child: ChatBubble(
                              message: msg,
                              selected: isSelected,
                              onLongPress: () => _onMessageLongPress(msg),
                            ),
                          );
                        },
                      ),
          ),
          // Input bar
          _buildInputBar(theme),
        ],
      ),
    );
  }

  Widget _buildInputBar(ThemeData theme) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 4,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),
            FloatingActionButton.small(
              heroTag: 'conversation_send_fab',
              onPressed: _sendMessage,
              child: const Icon(Icons.send_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
