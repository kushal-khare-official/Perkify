import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/data/services/sms_platform_service.dart';

final _contactsProvider =
    FutureProvider<List<DeviceContact>>((ref) async {
  final smsService = ref.watch(smsPlatformServiceProvider);
  return smsService.getContacts();
});

class ContactPickerScreen extends ConsumerStatefulWidget {
  const ContactPickerScreen({super.key});

  @override
  ConsumerState<ContactPickerScreen> createState() =>
      _ContactPickerScreenState();
}

class _ContactPickerScreenState extends ConsumerState<ContactPickerScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contactsAsync = ref.watch(_contactsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Contact'),
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search contacts...',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: theme.colorScheme.surfaceContainerHighest,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
              onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
            ),
          ),
          // Contacts list
          Expanded(
            child: contactsAsync.when(
              data: (contacts) {
                final filtered = _searchQuery.isEmpty
                    ? contacts
                    : contacts
                        .where((c) =>
                            c.name.toLowerCase().contains(_searchQuery) ||
                            c.number.contains(_searchQuery))
                        .toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      _searchQuery.isEmpty
                          ? 'No contacts found'
                          : 'No results for "$_searchQuery"',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.5),
                      ),
                    ),
                  );
                }

                return _buildContactList(theme, filtered);
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactList(ThemeData theme, List<DeviceContact> contacts) {
    // Group by first letter
    final groups = <String, List<DeviceContact>>{};
    for (final c in contacts) {
      final letter = c.name.isNotEmpty ? c.name[0].toUpperCase() : '#';
      groups.putIfAbsent(letter, () => []).add(c);
    }

    final sortedKeys = groups.keys.toList()..sort();

    return ListView.builder(
      itemCount: sortedKeys.length,
      itemBuilder: (context, sectionIndex) {
        final letter = sortedKeys[sectionIndex];
        final sectionContacts = groups[letter]!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                letter,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            // Contact items
            ...sectionContacts.map((contact) => ListTile(
              leading: CircleAvatar(
                backgroundColor:
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
                child: Text(
                  contact.name.isNotEmpty ? contact.name[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              title: Text(contact.name),
              subtitle: Text(contact.number),
              onTap: () => context.pop(contact.number),
            )),
          ],
        );
      },
    );
  }
}
