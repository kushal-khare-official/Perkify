import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:perkify/data/services/sms_platform_service.dart';

const _kOnboardingCompleteKey = 'onboarding_complete';
const _kDefaultSmsDismissedKey = 'default_sms_dismissed';

/// Whether the user has completed the onboarding flow.
final onboardingCompleteProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_kOnboardingCompleteKey) ?? false;
});

/// Whether the app is the current default SMS handler.
final isDefaultSmsProvider = FutureProvider<bool>((ref) async {
  final smsService = ref.read(smsPlatformServiceProvider);
  return smsService.isDefaultSmsApp();
});

/// Whether the user has dismissed the "set as default SMS" banner on Home.
final defaultSmsDismissedProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_kDefaultSmsDismissedKey) ?? false;
});

/// Marks onboarding as complete.
Future<void> markOnboardingComplete() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_kOnboardingCompleteKey, true);
}

/// Marks the default SMS prompt as dismissed (user chose to skip).
Future<void> dismissDefaultSmsPrompt() async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_kDefaultSmsDismissedKey, true);
}
