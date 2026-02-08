import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/providers/ai_provider.dart';
import 'package:perkify/providers/theme_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final aiState = ref.watch(aiStateProvider);

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(
            left: 16,
            right: 16,
            top: 16,
            bottom: 88,
          ),
          children: [
            Text('Settings', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 24),

            // --- AI Engine Status ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: ListTile(
                  leading: Icon(
                    aiState.isLoading
                        ? Icons.hourglass_top_rounded
                        : aiState.activeEngine == 'gemini_nano'
                            ? Icons.auto_awesome
                            : aiState.activeEngine == 'mediapipe_gemma'
                                ? Icons.psychology_rounded
                                : Icons.text_fields_rounded,
                    color: aiState.isInitialized && aiState.activeEngine != 'none'
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outline,
                  ),
                  title: Text(
                    'AI Engine',
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    aiState.isLoading
                        ? 'Initializing...'
                        : aiState.engineDisplayName,
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: aiState.isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Chip(
                          label: Text(
                            aiState.activeEngine != 'none' ? 'Active' : 'Fallback',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: aiState.activeEngine != 'none'
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.outline,
                            ),
                          ),
                          backgroundColor: aiState.activeEngine != 'none'
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.surfaceContainerHighest,
                          side: BorderSide.none,
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // --- Dark Mode ---
            Card(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: SwitchListTile(
                  title: Text(
                    'Dark Mode',
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Toggle between light and dark theme',
                    style: theme.textTheme.bodySmall,
                  ),
                  secondary: Icon(
                    themeMode == ThemeMode.dark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  value: themeMode == ThemeMode.dark,
                  onChanged: (value) {
                    ref.read(themeModeProvider.notifier).set(
                      value ? ThemeMode.dark : ThemeMode.light,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: ListTile(
                  leading: Icon(
                    Icons.cloud_upload_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    'Cloud Backup',
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Sign in to backup your deals',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: ListTile(
                  leading: Icon(
                    Icons.notifications_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    'Notifications',
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Deal expiry reminders',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: ListTile(
                  leading: Icon(
                    Icons.info_outline_rounded,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text(
                    'About Perkify',
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(
                    'Version 0.1.0',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
