import 'package:equatable/equatable.dart';

/// The type of financial transaction.
enum TransactionType {
  debit, // Spend / expense
  credit, // Income / refund / salary
  investment, // Mutual fund, SIP, FD, stocks
}

/// Payment method used for the transaction.
enum PaymentMethod { upi, card, netbanking, wallet, cash, other }

/// Spending category for transactions.
enum SpendCategory {
  food('Food & Dining'),
  shopping('Shopping'),
  transport('Transport'),
  bills('Bills & Utilities'),
  entertainment('Entertainment'),
  health('Health'),
  travel('Travel'),
  transfers('Transfers'),
  subscriptions('Subscriptions'),
  investments('Investments'),
  salary('Salary & Income'),
  creditCardBill('Credit Card Bill'),
  investmentWithdrawal('Investment Withdrawal'),
  other('Other');

  const SpendCategory(this.label);
  final String label;
}

class FinancialTransaction extends Equatable {
  final int? id;
  final int? smsId;
  final double amount;
  final String merchant;
  final SpendCategory category;
  final TransactionType transactionType;
  final String? accountInfo; // Last 4 digits
  final PaymentMethod paymentMethod;
  final DateTime date;
  final DateTime createdAt;
  final int? customCategoryId;
  final bool isRefund;

  const FinancialTransaction({
    this.id,
    this.smsId,
    required this.amount,
    required this.merchant,
    this.category = SpendCategory.other,
    required this.transactionType,
    this.accountInfo,
    this.paymentMethod = PaymentMethod.other,
    required this.date,
    required this.createdAt,
    this.customCategoryId,
    this.isRefund = false,
  });

  FinancialTransaction copyWith({
    int? id,
    int? smsId,
    double? amount,
    String? merchant,
    SpendCategory? category,
    TransactionType? transactionType,
    String? accountInfo,
    PaymentMethod? paymentMethod,
    DateTime? date,
    DateTime? createdAt,
    int? customCategoryId,
    bool? isRefund,
  }) {
    return FinancialTransaction(
      id: id ?? this.id,
      smsId: smsId ?? this.smsId,
      amount: amount ?? this.amount,
      merchant: merchant ?? this.merchant,
      category: category ?? this.category,
      transactionType: transactionType ?? this.transactionType,
      accountInfo: accountInfo ?? this.accountInfo,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
      customCategoryId: customCategoryId ?? this.customCategoryId,
      isRefund: isRefund ?? this.isRefund,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'smsId': smsId,
      'amount': amount,
      'merchant': merchant,
      'category': category.index,
      'transactionType': transactionType.index,
      'accountInfo': accountInfo,
      'paymentMethod': paymentMethod.index,
      'date': date.millisecondsSinceEpoch,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'customCategoryId': customCategoryId,
      'isRefund': isRefund ? 1 : 0,
    };
  }

  factory FinancialTransaction.fromMap(Map<String, dynamic> map) {
    return FinancialTransaction(
      id: map['id'] as int?,
      smsId: map['smsId'] as int?,
      amount: (map['amount'] as num?)?.toDouble() ?? 0,
      merchant: map['merchant'] as String? ?? 'Unknown',
      category:
          SpendCategory.values[((map['category'] as int?) ??
                  SpendCategory.other.index)
              .clamp(0, SpendCategory.values.length - 1)],
      transactionType:
          TransactionType.values[((map['transactionType'] as int?) ?? 0).clamp(
            0,
            TransactionType.values.length - 1,
          )],
      accountInfo: map['accountInfo'] as String?,
      paymentMethod: PaymentMethod.values[(map['paymentMethod'] as int?) ?? 5],
      date: DateTime.fromMillisecondsSinceEpoch((map['date'] as int?) ?? 0),
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        (map['createdAt'] as int?) ?? 0,
      ),
      customCategoryId: map['customCategoryId'] as int?,
      isRefund: (map['isRefund'] as int?) == 1,
    );
  }

  @override
  List<Object?> get props => [
    id,
    smsId,
    amount,
    merchant,
    category,
    transactionType,
    accountInfo,
    paymentMethod,
    date,
    createdAt,
    customCategoryId,
    isRefund,
  ];
}
