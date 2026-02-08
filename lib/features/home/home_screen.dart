import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/core/router/app_router.dart';
import 'package:perkify/core/theme/app_theme.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/services/contact_service.dart';
import 'package:perkify/data/services/notification_service.dart';
import 'package:perkify/data/services/sms_platform_service.dart';
import 'package:perkify/features/home/widgets/expiring_soon_list.dart';
import 'package:perkify/features/home/widgets/recent_deals_feed.dart';
import 'package:perkify/features/home/widgets/savings_hero_card.dart';
import 'package:perkify/features/home/widgets/top_deals_section.dart';
import 'package:perkify/ml/sms_ai_agent.dart';
import 'package:perkify/ml/sms_processor.dart';
import 'package:perkify/providers/deal_providers.dart';
import 'package:perkify/providers/finance_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  bool _hasScanned = false;
  bool _isDefaultSms = true; // assume true until checked
  bool _bannerDismissed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Auto-scan SMS on first load
    Future.microtask(_initialScan);
    // Check default SMS status
    Future.microtask(_checkDefaultSms);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Re-check default SMS status when user returns to the app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkDefaultSms();
    }
  }

  Future<void> _checkDefaultSms() async {
    final isDefault =
        await ref.read(smsPlatformServiceProvider).isDefaultSmsApp();
    if (mounted) {
      setState(() => _isDefaultSms = isDefault);
    }
  }

  Future<void> _initialScan() async {
    if (_hasScanned) return;
    _hasScanned = true;
    await _scanAndRefresh();
  }

  static const _kLastProcessedTimestamp = 'last_processed_sms_timestamp';

  /// Load the timestamp of the most recently processed SMS.
  Future<int> _getLastProcessedTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kLastProcessedTimestamp) ?? 0;
  }

  /// Persist the timestamp of the most recently processed SMS.
  Future<void> _setLastProcessedTimestamp(int timestamp) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastProcessedTimestamp, timestamp);
  }

  /// Fetch new SMS from the native side, process through the AI agent,
  /// then refresh the UI providers.
  ///
  /// Only SMS messages that have not been processed yet are fetched:
  /// - **Pending**: Messages captured by the BroadcastReceiver since last poll.
  /// - **Existing**: Messages from the system inbox newer than the last
  ///   processed timestamp (avoids re-reading the entire inbox every time).
  Future<void> _scanAndRefresh() async {
    debugPrint('[Perkify] _scanAndRefresh started');
    try {
      final smsService = ref.read(smsPlatformServiceProvider);
      final processor = ref.read(smsProcessorProvider);
      final lastTimestamp = await _getLastProcessedTimestamp();
      debugPrint('[Perkify] Last processed timestamp: $lastTimestamp');

      int newestTimestamp = lastTimestamp;
      final allProcessed = <SmsMessage>[];

      // 1. Get newly received SMS (from SmsReceiver BroadcastReceiver)
      final pending = await smsService.getPendingMessages();
      debugPrint('[Perkify] Pending messages: ${pending.length}');
      if (pending.isNotEmpty) {
        final results = await processor.processBatch(pending);
        allProcessed.addAll(results);
        debugPrint('[Perkify] Processed ${results.length} pending messages');
        for (final raw in pending) {
          if (raw.timestamp > newestTimestamp) {
            newestTimestamp = raw.timestamp;
          }
        }
      }

      // 2. Scan existing SMS from the system inbox, only newer than
      //    what we've already processed.
      final existing = await smsService.getExistingSms(
        limit: 200,
        sinceTimestamp: lastTimestamp,
      );
      debugPrint('[Perkify] Unprocessed messages from inbox: ${existing.length}');
      if (existing.isNotEmpty) {
        final results = await processor.processBatch(existing);
        allProcessed.addAll(results);
        debugPrint('[Perkify] Processed ${results.length} existing messages');
        for (final raw in existing) {
          if (raw.timestamp > newestTimestamp) {
            newestTimestamp = raw.timestamp;
          }
        }
      }

      // 3. Persist the newest timestamp so subsequent refreshes skip
      //    already-processed messages.
      if (newestTimestamp > lastTimestamp) {
        await _setLastProcessedTimestamp(newestTimestamp);
        debugPrint(
          '[Perkify] Updated last processed timestamp: $newestTimestamp',
        );
      }

      // 4. Send notifications for newly processed personal messages
      await _notifyPersonalMessages(allProcessed);

      // 5. Refresh all UI data (deals + finance)
      ref.invalidate(monthlySavingsProvider);
      ref.invalidate(expiringSoonDealsProvider);
      ref.invalidate(topDealsProvider);
      ref.invalidate(recentDealsProvider);
      ref.invalidate(monthlySpendProvider);
      ref.invalidate(lastMonthSpendProvider);
      ref.invalidate(monthlyIncomeProvider);
      ref.invalidate(monthlyInvestmentProvider);
      ref.invalidate(spendByCategoryProvider);
      ref.invalidate(recentTransactionsProvider);
      ref.invalidate(topMerchantsProvider);
      ref.invalidate(monthlySpendTrendProvider);
      debugPrint('[Perkify] Scan complete, providers refreshed');
    } catch (e, st) {
      debugPrint('[Perkify] Scan error: $e\n$st');
    }
  }

  /// Send a notification for each newly processed personal message
  /// (from real phone numbers, not corporate senders).
  Future<void> _notifyPersonalMessages(List<SmsMessage> processed) async {
    final personal = processed.where(
      (m) =>
          m.type == MessageType.personal &&
          !SmsAiAgent.isCorporateSender(m.sender) &&
          m.id != null,
    );
    if (personal.isEmpty) return;

    final notifService = ref.read(notificationServiceProvider);
    final contactService = ref.read(contactServiceProvider);

    // Batch-resolve contact names for the senders
    final senders = personal.map((m) => m.sender).toSet().toList();
    final contactNames = await contactService.resolveAll(senders);

    for (final msg in personal) {
      await notifService.showPersonalMessageNotification(
        messageId: msg.id!,
        sender: msg.sender,
        body: msg.body,
        contactName: contactNames[msg.sender],
      );
    }
    debugPrint(
      '[Perkify] Sent ${personal.length} personal message notifications',
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final monthlySavings = ref.watch(monthlySavingsProvider);
    final expiringSoon = ref.watch(expiringSoonDealsProvider);
    final topDeals = ref.watch(topDealsProvider);
    final recentDeals = ref.watch(recentDealsProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _scanAndRefresh,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 16,
                  bottom: 100,
                ),
                sliver: SliverList.list(
                  children: [
                    // App title with settings
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Perkify',
                            style: theme.textTheme.headlineMedium,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => context.push(AppRoutes.settings),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Default SMS prompt banner
                    if (!_isDefaultSms && !_bannerDismissed)
                      _buildDefaultSmsBanner(theme),

                    // Savings Hero Card
                    monthlySavings.when(
                      data: (amount) => SavingsHeroCard(
                        amount: amount,
                        onTap: () => context.push(AppRoutes.savingsDetail),
                      ),
                      loading: () => _buildShimmerCard(context),
                      error: (_, _) => SavingsHeroCard(
                        amount: 0,
                        onTap: () => context.push(AppRoutes.savingsDetail),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Expiring Soon
                    expiringSoon.when(
                      data: (deals) => ExpiringSoonList(
                        deals: deals,
                        onDealTap: (deal) {
                          if (deal.id != null) {
                            context.push('/deals/deal/${deal.id}');
                          }
                        },
                        onSeeAll: () => context.go(AppRoutes.deals),
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 24),

                    // Top Deals
                    topDeals.when(
                      data: (deals) => TopDealsSection(
                        deals: deals,
                        onDealTap: (deal) {
                          if (deal.id != null) {
                            context.push('/deals/deal/${deal.id}');
                          }
                        },
                        onSeeAll: () => context.go(AppRoutes.deals),
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: 24),

                    // Recently Found
                    recentDeals.when(
                      data: (deals) => RecentDealsFeed(
                        deals: deals,
                        onDealTap: (deal) {
                          if (deal.id != null) {
                            context.push('/deals/deal/${deal.id}');
                          }
                        },
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),

                    // Empty state when all sections are empty
                    if (_allEmpty(
                      expiringSoon.value,
                      topDeals.value,
                      recentDeals.value,
                    ))
                      _buildEmptyState(context),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _allEmpty(List? expiring, List? top, List? recent) {
    return (expiring?.isEmpty ?? true) &&
        (top?.isEmpty ?? true) &&
        (recent?.isEmpty ?? true);
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.local_offer_rounded,
            size: 64,
            color: theme.colorScheme.primary.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No deals found yet',
            style: theme.textTheme.titleMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Pull down to scan your SMS\nor set Perkify as your default SMS app',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerCard(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 200),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(24),
      ),
    );
  }

  Widget _buildDefaultSmsBanner(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.secondaryAmber.withValues(alpha: 0.12),
              AppTheme.secondaryAmber.withValues(alpha: 0.06),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppTheme.secondaryAmber.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryAmber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.sms_rounded,
                    color: AppTheme.secondaryAmber,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Set as Default SMS App',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Required to automatically find deals in your messages',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                // Dismiss button
                GestureDetector(
                  onTap: () => setState(() => _bannerDismissed = true),
                  child: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  ref.read(smsPlatformServiceProvider).requestDefaultSmsApp();
                },
                icon: const Icon(Icons.shield_rounded, size: 18),
                label: const Text('Set as Default'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.secondaryAmber,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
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
