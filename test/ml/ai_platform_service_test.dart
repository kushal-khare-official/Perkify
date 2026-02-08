import 'package:flutter_test/flutter_test.dart';
import 'package:perkify/ml/ai_platform_service.dart';

void main() {
  group('AiSmsResult', () {
    test('parses deal response correctly', () {
      final json = {
        'classification': 'deal',
        'hasDeal': true,
        'engine': 'gemini_nano',
        'deal': {
          'brand': 'Amazon',
          'couponCode': 'FLAT50',
          'discountPercent': 50.0,
          'discountAmount': null,
          'description': 'Get 50% off on electronics',
          'expiryDate': '2026-03-15',
          'category': 'electronics',
          'qualityScore': 85,
        },
      };

      final result = AiSmsResult.fromJson(json);

      expect(result.classification, 'deal');
      expect(result.hasDeal, true);
      expect(result.engine, 'gemini_nano');
      expect(result.isAiPowered, true);
      expect(result.deal, isNotNull);
      expect(result.deal!.brand, 'Amazon');
      expect(result.deal!.couponCode, 'FLAT50');
      expect(result.deal!.discountPercent, 50.0);
      expect(result.deal!.discountAmount, isNull);
      expect(result.deal!.description, 'Get 50% off on electronics');
      expect(result.deal!.expiryDate, '2026-03-15');
      expect(result.deal!.category, 'electronics');
      expect(result.deal!.qualityScore, 85);
    });

    test('parses personal message (no deal)', () {
      final json = {
        'classification': 'personal',
        'hasDeal': false,
        'engine': 'gemini_nano',
        'deal': null,
      };

      final result = AiSmsResult.fromJson(json);

      expect(result.classification, 'personal');
      expect(result.hasDeal, false);
      expect(result.deal, isNull);
    });

    test('parses transactional message', () {
      final json = {
        'classification': 'transactional',
        'hasDeal': false,
        'engine': 'mediapipe_gemma',
      };

      final result = AiSmsResult.fromJson(json);

      expect(result.classification, 'transactional');
      expect(result.isAiPowered, true);
    });

    test('handles missing fields gracefully', () {
      final json = <String, dynamic>{};

      final result = AiSmsResult.fromJson(json);

      expect(result.classification, 'personal');
      expect(result.hasDeal, false);
      expect(result.engine, 'none');
      expect(result.isAiPowered, false);
    });

    test('isAiPowered returns false for fallback engine', () {
      final result = AiSmsResult(
        classification: 'personal',
        hasDeal: false,
        engine: 'none',
      );
      expect(result.isAiPowered, false);

      final fallback = AiSmsResult(
        classification: 'personal',
        hasDeal: false,
        engine: 'fallback',
      );
      expect(fallback.isAiPowered, false);
    });
  });

  group('AiDealResult', () {
    test('parses numeric types correctly', () {
      final json = {
        'brand': 'Swiggy',
        'couponCode': 'SAVE100',
        'discountPercent': 0,
        'discountAmount': 100,
        'qualityScore': 72,
        'category': 'food',
      };

      final deal = AiDealResult.fromJson(json);

      expect(deal.brand, 'Swiggy');
      expect(deal.couponCode, 'SAVE100');
      expect(deal.discountPercent, 0.0);
      expect(deal.discountAmount, 100.0);
      expect(deal.qualityScore, 72);
      expect(deal.category, 'food');
    });

    test('handles string discount values', () {
      final json = {
        'brand': 'Test',
        'discountPercent': '25',
        'discountAmount': '500',
      };

      final deal = AiDealResult.fromJson(json);

      expect(deal.discountPercent, 25.0);
      expect(deal.discountAmount, 500.0);
    });

    test('defaults missing fields', () {
      final json = <String, dynamic>{};

      final deal = AiDealResult.fromJson(json);

      expect(deal.brand, 'Unknown');
      expect(deal.couponCode, isNull);
      expect(deal.discountPercent, isNull);
      expect(deal.discountAmount, isNull);
      expect(deal.qualityScore, 50);
      expect(deal.category, 'other');
    });
  });
}
