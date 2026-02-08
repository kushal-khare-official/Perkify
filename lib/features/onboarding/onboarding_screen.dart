import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:perkify/core/router/app_router.dart';
import 'package:perkify/core/theme/app_theme.dart';
import 'package:perkify/data/services/sms_platform_service.dart';
import 'package:perkify/providers/onboarding_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with WidgetsBindingObserver {
  final _pageController = PageController();
  int _currentPage = 0;
  bool _isDefaultSms = false;
  bool _hasRequestedDefault = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkDefaultStatus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pageController.dispose();
    super.dispose();
  }

  /// Re-check default SMS status when user returns from system dialog.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _hasRequestedDefault) {
      _checkDefaultStatus();
    }
  }

  Future<void> _checkDefaultStatus() async {
    final isDefault =
        await ref.read(smsPlatformServiceProvider).isDefaultSmsApp();
    if (mounted) {
      setState(() => _isDefaultSms = isDefault);
    }
  }

  Future<void> _completeOnboarding() async {
    await markOnboardingComplete();
    // Update the cached flag so router doesn't redirect back
    markOnboardingCompleteInRouter();
    if (mounted) {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (page) {
                  setState(() => _currentPage = page);
                },
                children: [
                  _buildPage(
                    theme: theme,
                    icon: Icons.sms_rounded,
                    iconColor: AppTheme.primaryTeal,
                    title: 'Smart SMS Manager',
                    description:
                        'Perkify automatically reads your SMS messages to find deals, coupons, and offers hiding in your inbox.',
                  ),
                  _buildPage(
                    theme: theme,
                    icon: Icons.local_offer_rounded,
                    iconColor: AppTheme.secondaryAmber,
                    title: 'Discover Deals',
                    description:
                        'We extract coupon codes, discount amounts, and expiry dates so you never miss a great deal.',
                  ),
                  _buildPage(
                    theme: theme,
                    icon: Icons.savings_rounded,
                    iconColor: AppTheme.primaryTeal,
                    title: 'Track Your Savings',
                    description:
                        'See how much you\'ve saved, earn achievement badges, and watch your savings grow over time.',
                  ),
                  _buildPermissionPage(theme),
                ],
              ),
            ),
            // Page indicators
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: index == _currentPage ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: index == _currentPage
                          ? theme.colorScheme.primary
                          : theme.colorScheme.primary.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
            ),
            // Action buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (_currentPage < 3) {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeInOut,
                          );
                        } else {
                          _completeOnboarding();
                        }
                      },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: Text(
                        _currentPage < 3
                            ? 'Next'
                            : _isDefaultSms
                                ? 'Get Started'
                                : 'Skip for Now',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage({
    required ThemeData theme,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
  }) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 56, color: iconColor),
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                duration: 600.ms,
              ),
          const SizedBox(height: 32),
          Text(
            title,
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 200.ms, duration: 500.ms),
          const SizedBox(height: 16),
          Text(
            description,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 400.ms, duration: 500.ms),
        ],
      ),
    );
  }

  Widget _buildPermissionPage(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Animated icon that changes when set as default
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            child: Container(
              key: ValueKey(_isDefaultSms),
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: _isDefaultSms
                    ? AppTheme.primaryTeal.withValues(alpha: 0.15)
                    : AppTheme.primaryTeal.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isDefaultSms
                    ? Icons.check_circle_rounded
                    : Icons.shield_rounded,
                size: 56,
                color: _isDefaultSms
                    ? AppTheme.primaryTeal
                    : AppTheme.primaryTeal,
              ),
            ),
          )
              .animate()
              .fadeIn(duration: 600.ms)
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1, 1),
                duration: 600.ms,
              ),
          const SizedBox(height: 32),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              _isDefaultSms ? 'You\'re All Set!' : 'Set as Default SMS',
              key: ValueKey(_isDefaultSms),
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: Text(
              _isDefaultSms
                  ? 'Perkify is your default SMS app. We\'ll automatically find deals and coupons in your messages.'
                  : 'To find deals in your SMS, Perkify needs to be your default SMS app. All messages stay on your device.',
              key: ValueKey('desc_$_isDefaultSms'),
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          if (!_isDefaultSms)
            FilledButton.icon(
              onPressed: () async {
                _hasRequestedDefault = true;
                await ref
                    .read(smsPlatformServiceProvider)
                    .requestDefaultSmsApp();
              },
              icon: const Icon(Icons.sms_rounded),
              label: const Text('Set as Default SMS App'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
              ),
            ).animate().fadeIn(delay: 600.ms, duration: 500.ms),
          if (_isDefaultSms)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.primaryTeal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppTheme.primaryTeal.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.primaryTeal,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Default SMS App',
                    style: TextStyle(
                      color: AppTheme.primaryTeal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(duration: 400.ms)
                .scale(
                  begin: const Offset(0.9, 0.9),
                  end: const Offset(1, 1),
                  duration: 400.ms,
                ),
          const SizedBox(height: 16),
          Text(
            'Your SMS data never leaves your device',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
            ),
          ),
        ],
      ),
    );
  }
}
