import 'package:equatable/equatable.dart';
import 'package:perkify/core/constants/categories.dart';

class Deal extends Equatable {
  final int? id;
  final int? smsId; // Link back to the originating SMS
  final String brand;
  final String? couponCode;
  final double? discountPercent;
  final double? discountAmount; // Flat discount in currency
  final String? description; // Short deal description
  final DateTime? expiryDate;
  final DealCategory category;
  final bool isUsed;
  final bool isExpired;
  final double? savedAmount; // Amount user saved by using this deal
  final int qualityScore; // AI-assigned quality score 0-100
  final DateTime createdAt;

  const Deal({
    this.id,
    this.smsId,
    required this.brand,
    this.couponCode,
    this.discountPercent,
    this.discountAmount,
    this.description,
    this.expiryDate,
    this.category = DealCategory.other,
    this.isUsed = false,
    this.isExpired = false,
    this.savedAmount,
    this.qualityScore = 50,
    required this.createdAt,
  });

  /// The best discount display string (e.g., "40% OFF" or "Rs 200 OFF").
  String get discountDisplay {
    if (discountPercent != null && discountPercent! > 0) {
      return '${discountPercent!.toStringAsFixed(0)}% OFF';
    }
    if (discountAmount != null && discountAmount! > 0) {
      return 'Rs ${discountAmount!.toStringAsFixed(0)} OFF';
    }
    return 'DEAL';
  }

  /// Smart ranking score combining AI quality assessment with urgency.
  /// Uses the AI-assigned qualityScore as the base, boosted by time pressure.
  double get valueScore {
    double score = qualityScore.toDouble();
    // Boost expiring-soon deals (urgency factor)
    if (expiryDate != null) {
      final hoursLeft = expiryDate!.difference(DateTime.now()).inHours;
      if (hoursLeft > 0 && hoursLeft < 6) {
        score += 25; // Expiring very soon
      } else if (hoursLeft > 0 && hoursLeft < 24) {
        score += 15; // Expiring today
      } else if (hoursLeft > 0 && hoursLeft < 48) {
        score += 10; // Expiring tomorrow
      }
    }
    return score;
  }

  /// Whether this deal is still active (not used, not expired).
  bool get isActive {
    if (isUsed || isExpired) return false;
    if (expiryDate != null && expiryDate!.isBefore(DateTime.now())) {
      return false;
    }
    return true;
  }

  /// Masked coupon code for display (e.g., "SUM***20").
  String get maskedCode {
    if (couponCode == null || couponCode!.length < 4) return couponCode ?? '';
    final len = couponCode!.length;
    final visibleStart = (len * 0.3).ceil();
    final visibleEnd = (len * 0.3).ceil();
    final masked = len - visibleStart - visibleEnd;
    return '${couponCode!.substring(0, visibleStart)}'
        '${'*' * (masked > 0 ? masked : 1)}'
        '${couponCode!.substring(len - visibleEnd)}';
  }

  Deal copyWith({
    int? id,
    int? smsId,
    String? brand,
    String? couponCode,
    double? discountPercent,
    double? discountAmount,
    String? description,
    DateTime? expiryDate,
    DealCategory? category,
    bool? isUsed,
    bool? isExpired,
    double? savedAmount,
    int? qualityScore,
    DateTime? createdAt,
  }) {
    return Deal(
      id: id ?? this.id,
      smsId: smsId ?? this.smsId,
      brand: brand ?? this.brand,
      couponCode: couponCode ?? this.couponCode,
      discountPercent: discountPercent ?? this.discountPercent,
      discountAmount: discountAmount ?? this.discountAmount,
      description: description ?? this.description,
      expiryDate: expiryDate ?? this.expiryDate,
      category: category ?? this.category,
      isUsed: isUsed ?? this.isUsed,
      isExpired: isExpired ?? this.isExpired,
      savedAmount: savedAmount ?? this.savedAmount,
      qualityScore: qualityScore ?? this.qualityScore,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'smsId': smsId,
      'brand': brand,
      'couponCode': couponCode,
      'discountPercent': discountPercent,
      'discountAmount': discountAmount,
      'description': description,
      'expiryDate': expiryDate?.millisecondsSinceEpoch,
      'category': category.index,
      'isUsed': isUsed ? 1 : 0,
      'isExpired': isExpired ? 1 : 0,
      'savedAmount': savedAmount,
      'qualityScore': qualityScore,
      'createdAt': createdAt.millisecondsSinceEpoch,
    };
  }

  factory Deal.fromMap(Map<String, dynamic> map) {
    return Deal(
      id: map['id'] as int?,
      smsId: map['smsId'] as int?,
      brand: map['brand'] as String? ?? '',
      couponCode: map['couponCode'] as String?,
      discountPercent: (map['discountPercent'] as num?)?.toDouble(),
      discountAmount: (map['discountAmount'] as num?)?.toDouble(),
      description: map['description'] as String?,
      expiryDate:
          map['expiryDate'] != null
              ? DateTime.fromMillisecondsSinceEpoch(map['expiryDate'] as int)
              : null,
      category: DealCategory.values[(map['category'] as int?) ?? 7],
      isUsed: (map['isUsed'] as int?) == 1,
      isExpired: (map['isExpired'] as int?) == 1,
      savedAmount: (map['savedAmount'] as num?)?.toDouble(),
      qualityScore: (map['qualityScore'] as int?) ?? 50,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['createdAt'] as int?) ?? 0,
      ),
    );
  }

  @override
  List<Object?> get props => [
    id,
    smsId,
    brand,
    couponCode,
    discountPercent,
    discountAmount,
    description,
    expiryDate,
    category,
    isUsed,
    isExpired,
    savedAmount,
    qualityScore,
    createdAt,
  ];
}
