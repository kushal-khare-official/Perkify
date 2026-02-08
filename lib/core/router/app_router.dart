import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/core/widgets/floating_nav_bar.dart';
import 'package:perkify/features/home/home_screen.dart';
import 'package:perkify/features/deals/deals_browse_screen.dart';
import 'package:perkify/features/deals/category_deals_screen.dart';
import 'package:perkify/features/deals/deal_detail_screen.dart';
import 'package:perkify/features/messages/messages_screen.dart';
import 'package:perkify/features/messages/message_detail_screen.dart';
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
/// Call this after persisting to SharedPreferences.
void markOnboardingCompleteInRouter() {
  _onboardingComplete = true;
}

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRoutes.home,
  redirect: (context, state) {
    final isOnboarding = state.matchedLocation == AppRoutes.onboarding;

    // If onboarding hasn't been completed, redirect to onboarding
    if (_onboardingComplete == false && !isOnboarding) {
      return AppRoutes.onboarding;
    }

    // If onboarding is done, don't let user go back to onboarding
    if (_onboardingComplete == true && isOnboarding) {
      return AppRoutes.home;
    }

    return null; // no redirect
  },
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return _AppShell(navigationShell: navigationShell);
      },
      branches: [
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
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.messages,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: MessagesScreen(),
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
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.settings,
              pageBuilder: (context, state) => const NoTransitionPage(
                child: SettingsScreen(),
              ),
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
