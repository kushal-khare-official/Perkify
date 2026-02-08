import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/data/models/sms_message.dart';
import 'package:perkify/data/repositories/deal_repository.dart';
import 'package:perkify/data/repositories/sms_repository.dart';
import 'package:perkify/data/services/sms_platform_service.dart';
import 'package:perkify/ml/sms_ai_agent.dart';

/// Processes raw SMS through the [SmsAiAgent]:
/// 1. AI classifies (personal / promotional / transactional / deal)
/// 2. AI extracts deal data (brand, coupon, discount, expiry, category)
/// 3. AI scores deal quality (0-100)
/// 4. Results are stored in the local database
///
/// The agent falls back to keyword/regex heuristics automatically when
/// no on-device AI engine is available.
class SmsProcessor {
  final SmsRepository _smsRepo;
  final DealRepository _dealRepo;
  final SmsAiAgent _agent = SmsAiAgent();

  SmsProcessor(this._smsRepo, this._dealRepo);

  /// Initialize the AI engine. Call once at app startup.
  Future<void> initializeAi() => _agent.initialize();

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
}

final smsProcessorProvider = Provider<SmsProcessor>((ref) {
  return SmsProcessor(
    ref.watch(smsRepositoryProvider),
    ref.watch(dealRepositoryProvider),
  );
});
