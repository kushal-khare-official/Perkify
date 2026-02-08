import 'package:equatable/equatable.dart';
import 'package:perkify/core/constants/categories.dart';

class SavingsRecord extends Equatable {
  final int? id;
  final int dealId;
  final double amount;
  final DealCategory category;
  final String brand;
  final DateTime savedAt;

  const SavingsRecord({
    this.id,
    required this.dealId,
    required this.amount,
    required this.category,
    required this.brand,
    required this.savedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'dealId': dealId,
      'amount': amount,
      'category': category.index,
      'brand': brand,
      'savedAt': savedAt.millisecondsSinceEpoch,
    };
  }

  factory SavingsRecord.fromMap(Map<String, dynamic> map) {
    return SavingsRecord(
      id: map['id'] as int?,
      dealId: (map['dealId'] as int?) ?? 0,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      category: DealCategory.values[(map['category'] as int?) ?? 7],
      brand: map['brand'] as String? ?? '',
      savedAt: DateTime.fromMillisecondsSinceEpoch(
        (map['savedAt'] as int?) ?? 0,
      ),
    );
  }

  @override
  List<Object?> get props => [id, dealId, amount, category, brand, savedAt];
}
