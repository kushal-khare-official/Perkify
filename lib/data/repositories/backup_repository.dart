import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:perkify/data/models/deal.dart';
import 'package:perkify/data/models/savings_record.dart';
import 'package:perkify/data/repositories/deal_repository.dart';
import 'package:perkify/data/services/firebase_service.dart';

/// Handles cloud backup of deals and savings to Firestore.
/// SMS content never leaves the device - only deal metadata is backed up.
class BackupRepository {
  final FirebaseService _firebaseService;
  final DealRepository _dealRepo;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  BackupRepository(this._firebaseService, this._dealRepo);

  String? get _uid => _firebaseService.currentUser?.uid;

  /// Backup all active deals to Firestore.
  Future<void> backupDeals() async {
    if (_uid == null) return;

    final deals = await _dealRepo.getActiveDeals();
    final batch = _firestore.batch();
    final dealsCol = _firestore.collection('users/$_uid/deals');

    for (final deal in deals) {
      if (deal.id == null) continue;
      final doc = dealsCol.doc('${deal.id}');
      batch.set(doc, _dealToFirestore(deal));
    }

    await batch.commit();
  }

  /// Backup all savings records to Firestore.
  Future<void> backupSavings() async {
    if (_uid == null) return;

    final savings = await _dealRepo.getAllSavings();
    final batch = _firestore.batch();
    final savingsCol = _firestore.collection('users/$_uid/savings');

    for (final record in savings) {
      if (record.id == null) continue;
      final doc = savingsCol.doc('${record.id}');
      batch.set(doc, _savingsToFirestore(record));
    }

    await batch.commit();
  }

  /// Restore deals from Firestore backup.
  Future<List<Deal>> restoreDeals() async {
    if (_uid == null) return [];

    final snapshot =
        await _firestore.collection('users/$_uid/deals').get();

    return snapshot.docs
        .map((doc) => _dealFromFirestore(doc.data()))
        .toList();
  }

  /// Restore savings from Firestore backup.
  Future<List<SavingsRecord>> restoreSavings() async {
    if (_uid == null) return [];

    final snapshot =
        await _firestore.collection('users/$_uid/savings').get();

    return snapshot.docs
        .map((doc) => _savingsFromFirestore(doc.data()))
        .toList();
  }

  /// Full backup (deals + savings).
  Future<void> fullBackup() async {
    await backupDeals();
    await backupSavings();
  }

  // ── Firestore serialization ────────────────────────────────────────
  Map<String, dynamic> _dealToFirestore(Deal deal) {
    return {
      'brand': deal.brand,
      'couponCode': deal.couponCode,
      'discountPercent': deal.discountPercent,
      'discountAmount': deal.discountAmount,
      'description': deal.description,
      'expiryDate': deal.expiryDate?.millisecondsSinceEpoch,
      'category': deal.category.index,
      'isUsed': deal.isUsed,
      'isExpired': deal.isExpired,
      'savedAmount': deal.savedAmount,
      'qualityScore': deal.qualityScore,
      'createdAt': deal.createdAt.millisecondsSinceEpoch,
    };
  }

  Deal _dealFromFirestore(Map<String, dynamic> data) {
    return Deal.fromMap(data);
  }

  Map<String, dynamic> _savingsToFirestore(SavingsRecord record) {
    return {
      'dealId': record.dealId,
      'amount': record.amount,
      'category': record.category.index,
      'brand': record.brand,
      'savedAt': record.savedAt.millisecondsSinceEpoch,
    };
  }

  SavingsRecord _savingsFromFirestore(Map<String, dynamic> data) {
    return SavingsRecord.fromMap(data);
  }
}

final backupRepositoryProvider = Provider<BackupRepository>((ref) {
  return BackupRepository(
    ref.watch(firebaseServiceProvider),
    ref.watch(dealRepositoryProvider),
  );
});
