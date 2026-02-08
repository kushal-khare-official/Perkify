import 'package:flutter_test/flutter_test.dart';
import 'package:perkify/core/constants/categories.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/models/savings_record.dart';

void main() {
  group('SmsMessage', () {
    test('serialization round-trip', () {
      final original = SmsMessage(
        id: 1,
        sender: 'AD-AMAZON',
        body: 'Get 50% off with code FLAT50',
        receivedAt: DateTime(2026, 1, 15, 10, 30),
        isRead: true,
        type: MessageType.deal,
        dealId: 42,
      );

      final map = original.toMap();
      final restored = SmsMessage.fromMap(map);

      expect(restored.sender, original.sender);
      expect(restored.body, original.body);
      expect(restored.isRead, original.isRead);
      expect(restored.type, original.type);
      expect(restored.dealId, original.dealId);
    });

    test('copyWith creates modified copy', () {
      final msg = SmsMessage(
        sender: 'Test',
        body: 'Hello',
        receivedAt: DateTime.now(),
      );
      final updated = msg.copyWith(isRead: true, type: MessageType.promotional);

      expect(updated.isRead, true);
      expect(updated.type, MessageType.promotional);
      expect(updated.sender, 'Test');
    });
  });

  group('Deal', () {
    test('serialization round-trip', () {
      final original = Deal(
        id: 1,
        brand: 'Amazon',
        couponCode: 'FLAT50',
        discountPercent: 50,
        category: DealCategory.shopping,
        expiryDate: DateTime(2026, 3, 15),
        createdAt: DateTime.now(),
      );

      final map = original.toMap();
      final restored = Deal.fromMap(map);

      expect(restored.brand, original.brand);
      expect(restored.couponCode, original.couponCode);
      expect(restored.discountPercent, original.discountPercent);
      expect(restored.category, original.category);
    });

    test('discountDisplay shows percentage', () {
      final deal = Deal(
        brand: 'Test',
        discountPercent: 40,
        createdAt: DateTime.now(),
      );
      expect(deal.discountDisplay, '40% OFF');
    });

    test('discountDisplay shows flat amount', () {
      final deal = Deal(
        brand: 'Test',
        discountAmount: 200,
        createdAt: DateTime.now(),
      );
      expect(deal.discountDisplay, 'Rs 200 OFF');
    });

    test('maskedCode partially hides code', () {
      final deal = Deal(
        brand: 'Test',
        couponCode: 'SUMMER2026',
        createdAt: DateTime.now(),
      );
      final masked = deal.maskedCode;
      expect(masked.contains('*'), isTrue);
      expect(masked.length, deal.couponCode!.length);
    });

    test('isActive returns false for expired deal', () {
      final deal = Deal(
        brand: 'Test',
        expiryDate: DateTime.now().subtract(const Duration(days: 1)),
        createdAt: DateTime.now(),
      );
      expect(deal.isActive, false);
    });

    test('isActive returns false for used deal', () {
      final deal = Deal(
        brand: 'Test',
        isUsed: true,
        createdAt: DateTime.now(),
      );
      expect(deal.isActive, false);
    });

    test('valueScore ranks higher quality score first', () {
      final dealHigh = Deal(
        brand: 'A',
        discountPercent: 50,
        qualityScore: 85,
        createdAt: DateTime.now(),
      );
      final dealLow = Deal(
        brand: 'B',
        discountPercent: 20,
        qualityScore: 40,
        createdAt: DateTime.now(),
      );
      expect(dealHigh.valueScore, greaterThan(dealLow.valueScore));
    });

    test('valueScore boosts expiring-soon deals', () {
      final expiringDeal = Deal(
        brand: 'A',
        qualityScore: 50,
        expiryDate: DateTime.now().add(const Duration(hours: 3)),
        createdAt: DateTime.now(),
      );
      final normalDeal = Deal(
        brand: 'B',
        qualityScore: 50,
        expiryDate: DateTime.now().add(const Duration(days: 30)),
        createdAt: DateTime.now(),
      );
      expect(expiringDeal.valueScore, greaterThan(normalDeal.valueScore));
    });

    test('qualityScore persists through serialization', () {
      final deal = Deal(
        brand: 'Test',
        qualityScore: 92,
        createdAt: DateTime.now(),
      );
      final map = deal.toMap();
      final restored = Deal.fromMap(map);
      expect(restored.qualityScore, 92);
    });
  });

  group('SavingsRecord', () {
    test('serialization round-trip', () {
      final original = SavingsRecord(
        id: 1,
        dealId: 42,
        amount: 250.0,
        category: DealCategory.food,
        brand: 'Swiggy',
        savedAt: DateTime(2026, 1, 15),
      );

      final map = original.toMap();
      final restored = SavingsRecord.fromMap(map);

      expect(restored.dealId, original.dealId);
      expect(restored.amount, original.amount);
      expect(restored.category, original.category);
      expect(restored.brand, original.brand);
    });
  });
}
