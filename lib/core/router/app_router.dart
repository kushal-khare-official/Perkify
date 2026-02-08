import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/core/widgets/floating_nav_bar.dart';
import 'package:perkify/features/home/home_screen.dart';
import 'package:perkify/features/deals/deals_browse_screen.dart';
import 'package:perkify/features/deals/category_deals_screen.dart';
import 'package:perkify/features/deals/deal_detail_screen.dart';
import 'package:perkify/features/deals/deal_search_screen.dart';
import 'package:perkify/features/messages/conversations_screen.dart';
import 'package:perkify/features/messages/conversation_detail_screen.dart';
import 'package:perkify/features/messages/compose_screen.dart';
import 'package:perkify/features/messages/contact_picker_screen.dart';
import 'package:perkify/features/messages/message_search_screen.dart';
import 'package:perkify/features/messages/message_detail_screen.dart';
import 'package:perkify/features/finance/finance_screen.dart';
import 'package:perkify/features/finance/add_transaction_screen.dart';
import 'package:perkify/features/savings/savings_detail_screen.dart';
import 'package:perkify/features/onboarding/onboarding_screen.dart';
import 'package:perkify/features/settings/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Route path constants
class AppRoutes {
  static const onboarding = '/onboarding';
  static const home = '/home';
  static const deals = '/deals';
  static const messages = '/messages';
  static const finance = '/finance';
  static const settings = '/settings';
  static const savingsDetail = '/savings';
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Cache onboarding status so redirect is synchronous after first check.
bool? _onboardingComplete;

/// Pre-load the onboarding flag. Call once at startup.
Future<void> preloadOnboardingStatus() async {
  final prefs = await SharedPreferences.getInstance();
  _onboardingComplete = prefs.getBool('onboarding_complete') ?? false;
}

/// Mark onboarding as complete in the router cache.
void markOnboardingCompleteInRouter() {
  _onboardingComplete = true;
}

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.home,
  redirect: (context, state) {
    final isOnboarding = state.matchedLocation == AppRoutes.onboarding;

    if (_onboardingComplete == false && !isOnboarding) {
      return AppRoutes.onboarding;
    }
    if (_onboardingComplete == true && isOnboarding) {
      return AppRoutes.home;
    }
    return null;
  },
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return _AppShell(navigationShell: navigationShell);
      },
      branches: [
        // Tab 0: Home
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: HomeScreen(),
              ),
            ),
          ],
        ),
        // Tab 1: Deals
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.deals,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: DealsBrowseScreen(),
              ),
              routes: [
                GoRoute(
                  path: 'category/:categoryId',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final catId = int.parse(
                      state.pathParameters['categoryId'] ?? '0',
                    );
                    return CategoryDealsScreen(categoryIndex: catId);
                  },
                ),
                GoRoute(
                  path: 'deal/:dealId',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final dealId = int.parse(
                      state.pathParameters['dealId'] ?? '0',
                    );
                    return DealDetailScreen(dealId: dealId);
                  },
                ),
                GoRoute(
                  path: 'search',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) => const DealSearchScreen(),
                ),
              ],
            ),
          ],
        ),
        // Tab 2: Messages (Conversations)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.messages,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: ConversationsScreen(),
              ),
              routes: [
                GoRoute(
                  path: 'detail/:messageId',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final msgId = int.parse(
                      state.pathParameters['messageId'] ?? '0',
                    );
                    return MessageDetailScreen(messageId: msgId);
                  },
                ),
                GoRoute(
                  path: 'conversation/:sender',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final sender = Uri.decodeComponent(
                      state.pathParameters['sender'] ?? '',
                    );
                    return ConversationDetailScreen(sender: sender);
                  },
                ),
                GoRoute(
                  path: 'compose',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) {
                    final body = state.uri.queryParameters['body'];
                    return ComposeScreen(initialBody: body);
                  },
                ),
                GoRoute(
                  path: 'contacts',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) => const ContactPickerScreen(),
                ),
                GoRoute(
                  path: 'search',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) => const MessageSearchScreen(),
                ),
              ],
            ),
          ],
        ),
        // Tab 3: Finance
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.finance,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: FinanceScreen(),
              ),
              routes: [
                GoRoute(
                  path: 'add',
                  parentNavigatorKey: _rootNavigatorKey,
                  builder: (context, state) => const AddTransactionScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    // Savings detail (full-screen, outside shell)
    GoRoute(
      path: AppRoutes.savingsDetail,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SavingsDetailScreen(),
    ),
    // Settings (full-screen, accessed via app bar gear icon)
    GoRoute(
      path: AppRoutes.settings,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const SettingsScreen(),
    ),
    // Onboarding (full-screen)
    GoRoute(
      path: AppRoutes.onboarding,
      parentNavigatorKey: _rootNavigatorKey,
      builder: (context, state) => const OnboardingScreen(),
    ),
  ],
);

/// Root shell that wraps every tab with the floating bottom nav.
class _AppShell extends StatelessWidget {
  const _AppShell({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      extendBody: true,
      bottomNavigationBar: FloatingNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) => navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        ),
      ),
    );
  }
}
