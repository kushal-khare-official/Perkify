import 'package:perkify/data/database/category_override_dao.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/models/transaction.dart';
import 'package:perkify/data/repositories/deal_repository.dart';
import 'package:perkify/data/repositories/sms_repository.dart';
import 'package:perkify/data/repositories/transaction_repository.dart';
import 'package:perkify/data/services/sms_platform_service.dart';
import 'package:perkify/ml/sms_ai_agent.dart';

/// Processes raw SMS through the [SmsAiAgent]:
/// 1. AI classifies (personal / promotional / transactional / deal)
/// 2. AI extracts deal data (brand, coupon, discount, expiry, category)
/// 3. AI extracts transaction data (amount, merchant, category, payment method)
/// 4. AI scores deal quality (0-100)
/// 5. Results are stored in the local database
class SmsProcessor {
  final SmsRepository _smsRepo;
  final DealRepository _dealRepo;
  final TransactionRepository _txnRepo;
  final CategoryOverrideDao _overrideDao;
  final SmsAiAgent _agent = SmsAiAgent();

  SmsProcessor(
      this._smsRepo, this._dealRepo, this._txnRepo, this._overrideDao);

  /// Initialize the AI engine. Call once at app startup.
  Future<void> initializeAi() async {
    await _agent.initialize();
    await _loadOverrides();
  }

  /// Load user category overrides for AI learning.
  Future<void> _loadOverrides() async {
    final overrides = await _overrideDao.getAllAsMap();
    _agent.merchantOverrides = overrides.map(
      (key, value) => MapEntry(key, value.categoryIndex ?? -1),
    );
  }

  /// Reload overrides (call after a user reclassification).
  Future<void> reloadOverrides() => _loadOverrides();

  /// Whether the AI engine is ready for inference.
  bool get isAiReady => _agent.isAiReady;

  /// The name of the active AI engine (`gemini_nano`, `mediapipe_gemma`, `none`).
  String get activeEngine => _agent.activeEngine;

  /// Process a single raw SMS through the AI agent pipeline.
  Future<SmsMessage> process(RawSms raw) async {
    // 1. Run AI agent (classification + extraction + scoring)
    final result = await _agent.analyse(
      sender: raw.sender,
      body: raw.body,
    );

    // 2. Create message record
    var message = SmsMessage(
      sender: raw.sender,
      body: raw.body,
      receivedAt: DateTime.fromMillisecondsSinceEpoch(raw.timestamp),
      isRead: raw.isRead,
      type: result.type,
    );

    // 3. Insert into DB
    final msgId = await _smsRepo.addMessage(message);
    message = message.copyWith(id: msgId);

    // 4. If a deal was extracted, store it and link to the message
    if (result.hasDeal) {
      final dealWithSmsId = result.deal!.copyWith(smsId: msgId);
      final dealId = await _dealRepo.addDeal(dealWithSmsId);
      message = message.copyWith(dealId: dealId, type: MessageType.deal);
      await _smsRepo.updateMessage(message);
    }

    // 5. If a transaction was extracted, store it + detect refunds
    if (result.hasTransaction) {
      final txn = result.transaction!;
      final txnType = switch (txn.transactionType) {
        'credit' => TransactionType.credit,
        'investment' => TransactionType.investment,
        _ => TransactionType.debit,
      };
      final txnId = await _txnRepo.addTransaction(
        FinancialTransaction(
          smsId: msgId,
          amount: txn.amount,
          merchant: txn.merchant,
          category: _mapSpendCategory(txn.category),
          transactionType: txnType,
          accountInfo: txn.accountInfo,
          paymentMethod: _mapPaymentMethod(txn.paymentMethod),
          date: message.receivedAt,
          createdAt: DateTime.now(),
        ),
      );

      // 6. Refund detection: if this is a credit, find a matching debit
      //    with the exact same amount within 30 days and mark both as refund.
      if (txnType == TransactionType.credit) {
        final matchingDebit = await _txnRepo.findMatchingDebit(
          txn.amount,
          message.receivedAt,
        );
        if (matchingDebit != null && matchingDebit.id != null) {
          await _txnRepo.markAsRefund(matchingDebit.id!);
          await _txnRepo.markAsRefund(txnId);
        }
      }
    }

    return message;
  }

  /// Process a batch of raw SMS messages, skipping duplicates.
  Future<List<SmsMessage>> processBatch(List<RawSms> rawMessages) async {
    final processed = <SmsMessage>[];
    for (final raw in rawMessages) {
      final exists = await _smsRepo.messageExists(
        raw.sender,
        raw.body,
        raw.timestamp,
      );
      if (!exists) {
        processed.add(await process(raw));
      }
    }
    return processed;
  }

  SpendCategory _mapSpendCategory(String cat) => switch (cat) {
    'food' => SpendCategory.food,
    'shopping' => SpendCategory.shopping,
    'transport' => SpendCategory.transport,
    'bills' => SpendCategory.bills,
    'entertainment' => SpendCategory.entertainment,
    'health' => SpendCategory.health,
    'travel' => SpendCategory.travel,
    'transfers' => SpendCategory.transfers,
    'subscriptions' => SpendCategory.subscriptions,
    'investments' => SpendCategory.investments,
    'salary' => SpendCategory.salary,
    _ => SpendCategory.other,
  };

  PaymentMethod _mapPaymentMethod(String method) => switch (method) {
    'upi' => PaymentMethod.upi,
    'card' => PaymentMethod.card,
    'netbanking' => PaymentMethod.netbanking,
    'wallet' => PaymentMethod.wallet,
    _ => PaymentMethod.other,
  };
}

final smsProcessorProvider = Provider<SmsProcessor>((ref) {
  return SmsProcessor(
    ref.watch(smsRepositoryProvider),
    ref.watch(dealRepositoryProvider),
    ref.watch(transactionRepositoryProvider),
    ref.watch(categoryOverrideDaoProvider),
  );
});
