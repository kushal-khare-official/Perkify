import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/core/router/app_router.dart';
import 'package:perkify/core/theme/app_theme.dart';
import 'package:perkify/data/services/notification_service.dart';
import 'package:perkify/data/services/sms_platform_service.dart';
import 'package:perkify/providers/ai_provider.dart';
import 'package:perkify/providers/theme_provider.dart';

class PerkifyApp extends ConsumerStatefulWidget {
  const PerkifyApp({super.key});

  @override
  ConsumerState<PerkifyApp> createState() => _PerkifyAppState();
}

class _PerkifyAppState extends ConsumerState<PerkifyApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      // Initialize the on-device AI engine in the background
      ref.read(aiStateProvider.notifier).initialize();
      // Initialize notification service
      await ref.read(notificationServiceProvider).init();
      // Request runtime permissions (contacts + notifications)
      await ref.read(smsPlatformServiceProvider).requestAppPermissions();
    });
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'Perkify',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      routerConfig: appRouter,
    );
  }
}
