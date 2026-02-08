import 'package:flutter_test/flutter_test.dart';
import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/ml/sms_ai_agent.dart';

/// Tests for [SmsAiAgent] in fallback mode (no AI engine available).
///
/// When running in a test environment there is no native platform, so the
/// agent cannot initialise Gemini Nano or MediaPipe Gemma. Calling [analyse]
/// without [initialize] exercises the keyword/regex fallback path — exactly
/// the behaviour we want to verify here.
void main() {
  late SmsAiAgent agent;

  setUp(() {
    // Do NOT call agent.initialize() — we are testing the fallback path.
    agent = SmsAiAgent();
  });

  // ---------------------------------------------------------------------------
  // Classification (fallback)
  // ---------------------------------------------------------------------------
  group('Fallback classification', () {
    test('classifies personal messages', () async {
      final r = await agent.analyse(
        sender: '+919876543210',
        body: 'Hey, are we meeting for dinner tonight?',
      );
      expect(r.type, MessageType.personal);
      expect(r.hasDeal, false);
      expect(r.engine, 'none');
    });

    test('classifies deal messages', () async {
      final r = await agent.analyse(
        sender: 'AD-AMAZON',
        body:
            'Use code FLAT50 to get 50% off on your next order at Amazon. Valid till 15 Jan.',
      );
      expect(r.type, MessageType.deal);
      expect(r.hasDeal, true);
      expect(r.deal!.couponCode, 'FLAT50');
    });

    test('classifies promotional messages', () async {
      final r = await agent.analyse(
        sender: 'AD-BRAND',
        body:
            'Hurry! Limited time sale! Shop now at https://example.com. Grab exclusive items today. Reply STOP to opt out.',
      );
      expect(r.type, MessageType.promotional);
    });

    test('classifies transactional messages (OTP)', () async {
      final r = await agent.analyse(
        sender: 'VM-HDFC',
        body:
            'Your OTP is 482931. This one time password is valid for 5 minutes. Do not share with anyone.',
      );
      expect(r.type, MessageType.transactional);
      expect(r.hasDeal, false);
    });

    test('classifies transactional messages (delivery)', () async {
      final r = await agent.analyse(
        sender: 'AD-AMAZON',
        body:
            'Your order ID 12345 has been shipped and is out for delivery. Tracking number: AWB987654.',
      );
      expect(r.type, MessageType.transactional);
    });
  });

  // ---------------------------------------------------------------------------
  // Deal extraction (fallback)
  // ---------------------------------------------------------------------------
  group('Fallback deal extraction', () {
    test('extracts coupon code from "use code XXX"', () async {
      final r = await agent.analyse(
        sender: 'AD-AMAZON',
        body: 'Use code FLAT50 to get 50% off on your next order!',
      );
      expect(r.hasDeal, true);
      expect(r.deal!.couponCode, 'FLAT50');
    });

    test('extracts percentage discount', () async {
      final r = await agent.analyse(
        sender: 'AD-MYNTRA',
        body: 'Get 40% off on all items. Use code MEGA40.',
      );
      expect(r.hasDeal, true);
      expect(r.deal!.discountPercent, 40.0);
    });

    test('extracts flat rupee discount', () async {
      final r = await agent.analyse(
        sender: 'AD-SWIGGY',
        body: 'Flat Rs 200 off on orders above Rs 500.',
      );
      expect(r.hasDeal, true);
      expect(r.deal!.discountAmount, 200.0);
    });

    test('extracts brand from sender ID', () async {
      final r = await agent.analyse(
        sender: 'AD-FLIPKRT',
        body: 'Get 15% off. Use code SAVE15.',
      );
      expect(r.deal!.brand, 'Flipkart');
    });

    test('returns no deal when SMS has no offer data', () async {
      final r = await agent.analyse(
        sender: 'AD-AMAZON',
        body: 'Your order has been delivered. Thank you!',
      );
      // Transactional — no deal
      expect(r.hasDeal, false);
    });

    test('extracts expiry date from "valid till DD/MM/YYYY"', () async {
      final r = await agent.analyse(
        sender: 'AD-MYNTRA',
        body: 'Use code MEGA50 for 50% off. Valid till 15/03/2026.',
      );
      expect(r.deal!.expiryDate, isNotNull);
      expect(r.deal!.expiryDate!.month, 3);
      expect(r.deal!.expiryDate!.day, 15);
    });

    test('assigns qualityScore in fallback mode', () async {
      final r = await agent.analyse(
        sender: 'AD-AMAZON',
        body: 'Flat 60% off! Use code MEGA60 now.',
      );
      expect(r.deal, isNotNull);
      // 60% → high quality estimate
      expect(r.deal!.qualityScore, greaterThanOrEqualTo(60));
    });
  });

  // ---------------------------------------------------------------------------
  // Category classification (fallback)
  // ---------------------------------------------------------------------------
  group('Fallback category classification', () {
    test('classifies food category', () async {
      final r = await agent.analyse(
        sender: 'AD-SWIGGY',
        body: 'Order pizza and burger from Swiggy with 40% off! Use code EAT40.',
      );
      expect(r.deal!.category, DealCategory.food);
    });

    test('classifies shopping category', () async {
      final r = await agent.analyse(
        sender: 'AD-MYNTRA',
        body: 'Buy fashion clothing and shoes at Myntra sale! 30% off. Code STYLE30.',
      );
      expect(r.deal!.category, DealCategory.shopping);
    });

    test('classifies travel category', () async {
      final r = await agent.analyse(
        sender: 'AD-MAKEMYT',
        body:
            'Book your flight and hotel on MakeMyTrip at great prices! Flat Rs 500 off.',
      );
      expect(r.deal!.category, DealCategory.travel);
    });

    test('classifies entertainment category', () async {
      final r = await agent.analyse(
        sender: 'AD-NETFLIX',
        body:
            'Watch the latest movie on Netflix. Subscribe now! 50% off on annual plan. Code WATCH50.',
      );
      expect(r.deal!.category, DealCategory.entertainment);
    });

    test('classifies electronics category', () async {
      final r = await agent.analyse(
        sender: 'AD-SAMSUNG',
        body:
            'Buy the new Samsung mobile phone with exciting offer! Rs 2000 off.',
      );
      expect(r.deal!.category, DealCategory.electronics);
    });

    test('defaults to other for unknown categories', () async {
      final r = await agent.analyse(
        sender: 'AD-UNKNOWN',
        body: 'Special offer just for you! 20% discount. Code DEAL20.',
      );
      expect(r.deal!.category, DealCategory.other);
    });
  });

  // ---------------------------------------------------------------------------
  // SmsAnalysisResult
  // ---------------------------------------------------------------------------
  group('SmsAnalysisResult', () {
    test('isAiPowered is false in fallback mode', () async {
      final r = await agent.analyse(
        sender: '+91999',
        body: 'Hello world',
      );
      expect(r.isAiPowered, false);
      expect(r.engine, 'none');
    });
  });
}
