import 'package:flutter/material.dart';

enum MessageFilter { personal, all }

class MessageFilterChip extends StatelessWidget {
  const MessageFilterChip({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final MessageFilter selected;
  final ValueChanged<MessageFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          FilterChip(
            label: const Text('Personal'),
            selected: selected == MessageFilter.personal,
            onSelected: (_) => onChanged(MessageFilter.personal),
          ),
          const SizedBox(width: 8),
          FilterChip(
            label: const Text('All Messages'),
            selected: selected == MessageFilter.all,
            onSelected: (_) => onChanged(MessageFilter.all),
          ),
        ],
      ),
    );
  }
}
