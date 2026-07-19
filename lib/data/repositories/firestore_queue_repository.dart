import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/config/app_config.dart';
import '../../core/utils/day_key.dart';
import '../models/clinic_settings.dart';
import '../models/doctor.dart';
import '../models/token.dart';
import '../models/token_status.dart';
import 'queue_logic.dart';
import 'queue_repository.dart';

/// Real Cloud Firestore backend (PRD §17).
///
/// Reads use a single `where('date' == today)` query (auto-indexed) and filter
/// the rest in memory — so NO composite indexes are required on the client's
/// project. Writes follow the queue state machine in [QueueLogic], keeping a
/// single-active (one Called + one In-Consultation) invariant per doctor so all
/// three views stay perfectly in sync.
class FirestoreQueueRepository implements QueueRepository {
  FirestoreQueueRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _tokens =>
      _db.collection('tokens');
  CollectionReference<Map<String, dynamic>> get _doctors =>
      _db.collection('doctors');
  DocumentReference<Map<String, dynamic>> get _settingsDoc =>
      _db.collection('settings').doc('clinic');
  DocumentReference<Map<String, dynamic>> get _metaDoc =>
      _db.collection('settings').doc('_meta');

  @override
  Future<void> ensureDailyReset() async {
    final today = DayKey.today();
    final metaSnap = await _metaDoc.get();
    final lastReset = metaSnap.data()?['lastResetDate'] as String?;
    if (lastReset == today) return;

    // Archive the previous day's tokens into history/{date} (best-effort).
    if (lastReset != null) {
      final prev = await _tokens.where('date', isEqualTo: lastReset).get();
      if (prev.docs.isNotEmpty) {
        var batch = _db.batch();
        var ops = 0;
        for (final d in prev.docs) {
          batch.set(
            _db
                .collection('history')
                .doc(lastReset)
                .collection('tokens')
                .doc(d.id),
            d.data(),
          );
          if (++ops >= 400) {
            await batch.commit();
            batch = _db.batch();
            ops = 0;
          }
        }
        if (ops > 0) await batch.commit();
      }
    }

    // Transactionally claim the reset so two devices don't both run it.
    await _db.runTransaction((tx) async {
      final meta = await tx.get(_metaDoc);
      if (meta.data()?['lastResetDate'] == today) return;
      tx.set(_metaDoc, {'lastResetDate': today, 'counter': 0},
          SetOptions(merge: true));
    });

    // Reset all doctors to Available at day start (PRD §14).
    final docs = await _doctors.get();
    final batch = _db.batch();
    for (final d in docs.docs) {
      batch.update(d.reference, {
        'availabilityStatus': DoctorAvailability.available.wire,
        'lastManualStatus': DoctorAvailability.available.wire,
      });
    }
    await batch.commit();
  }

  /// All of today's tokens, ordered front → back by queue position.
  List<QueueToken> _mapSorted(QuerySnapshot<Map<String, dynamic>> snap) {
    final list =
        snap.docs.map((d) => QueueToken.fromMap(d.id, d.data())).toList();
    list.sort((a, b) {
      final c = a.orderIndex.compareTo(b.orderIndex);
      return c != 0 ? c : a.tokenNumber.compareTo(b.tokenNumber);
    });
    return list;
  }

  @override
  Stream<List<QueueToken>> watchTodayTokens() {
    return _tokens
        .where('date', isEqualTo: DayKey.today())
        .snapshots()
        .map(_mapSorted);
  }

  @override
  Stream<List<QueueToken>> watchDoctorQueue(String doctorId) {
    return watchTodayTokens()
        .map((all) => all.where((t) => t.doctorId == doctorId).toList());
  }

  @override
  Stream<List<Doctor>> watchDoctors() {
    return _doctors.snapshots().map((snap) =>
        snap.docs.map((d) => Doctor.fromMap(d.id, d.data())).toList());
  }

  @override
  Stream<ClinicSettings> watchSettings() {
    return _settingsDoc.snapshots().map((snap) => snap.exists
        ? ClinicSettings.fromMap(snap.data()!)
        : const ClinicSettings());
  }

  @override
  Future<void> updateSettings(ClinicSettings settings) =>
      _settingsDoc.set(settings.toMap(), SetOptions(merge: true));

  Future<List<QueueToken>> _todayTokens() async {
    final snap = await _tokens.where('date', isEqualTo: DayKey.today()).get();
    return _mapSorted(snap);
  }

  Future<List<QueueToken>> _doctorTokens(String doctorId) async {
    final all = await _todayTokens();
    return all.where((t) => t.doctorId == doctorId).toList();
  }

  @override
  Future<QueueToken> createToken({
    required String patientName,
    required String phone,
    required String doctorId,
  }) async {
    final today = DayKey.today();

    // Duplicate-phone guard (PRD §8) — date-only query, filter in memory.
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    final existingActive = (await _todayTokens()).where((t) =>
        t.status.isActive && t.phone.replaceAll(RegExp(r'\D'), '') == digits);
    if (existingActive.isNotEmpty) {
      throw DuplicateTokenError(existingActive.first);
    }

    final doctorSnap = await _doctors.doc(doctorId).get();
    final doctorName = doctorSnap.data()?['name'] as String? ?? 'Unknown';

    // Transactionally allocate the next sequence number (PRD §8).
    final newRef = _tokens.doc();
    return _db.runTransaction<QueueToken>((tx) async {
      final meta = await tx.get(_metaDoc);
      final data = meta.data();
      final storedDay = data?['lastResetDate'] as String?;
      final counter = (storedDay == today)
          ? ((data?['counter'] as num?)?.toInt() ?? 0)
          : 0;
      final next = counter + 1;

      tx.set(_metaDoc, {'lastResetDate': today, 'counter': next},
          SetOptions(merge: true));

      final t = QueueToken(
        id: newRef.id,
        tokenNumber: next,
        patientName: patientName.trim(),
        phone: phone.trim(),
        doctorId: doctorId,
        doctorName: doctorName,
        status: TokenStatus.waiting,
        createdAt: DateTime.now(),
        date: today,
        orderIndex: next.toDouble(), // arrives at the back in creation order
      );
      tx.set(newRef, {
        ...t.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return t;
    });
  }

  @override
  Future<void> editTokenPatient(String tokenId,
      {required String patientName, required String phone}) async {
    final snap = await _tokens.doc(tokenId).get();
    final t = QueueToken.fromMap(tokenId, snap.data() ?? {});
    if (t.status != TokenStatus.waiting) return;
    await _tokens.doc(tokenId).update({
      'patientName': patientName.trim(),
      'phone': phone.trim(),
    });
  }

  @override
  Future<void> cancelToken(String tokenId) =>
      _tokens.doc(tokenId).update({'status': TokenStatus.cancelled.wire});

  @override
  Future<void> restoreToken(String tokenId) async {
    final snap = await _tokens.doc(tokenId).get();
    final t = QueueToken.fromMap(tokenId, snap.data() ?? {});
    if (t.status != TokenStatus.cancelled && t.status != TokenStatus.noShow) {
      return;
    }
    // Restore to Waiting at the BACK of the queue (PRD §10).
    final tokens = await _doctorTokens(t.doctorId);
    await _tokens.doc(tokenId).update({
      'status': TokenStatus.waiting.wire,
      'skipCount': 0,
      'orderIndex': QueueLogic.backOrder(tokens),
      'calledAt': null,
    });
  }

  @override
  Future<void> advanceNext(String doctorId) async {
    final action = QueueLogic.nextAction(await _doctorTokens(doctorId));
    if (action == null) return;
    final update = <String, dynamic>{'status': action.to.wire};
    if (action.to == TokenStatus.called) {
      update['calledAt'] = FieldValue.serverTimestamp();
    }
    await _tokens.doc(action.token.id).update(update);
    if (action.to == TokenStatus.inConsultation) {
      await _doctors.doc(doctorId).update(
          {'availabilityStatus': DoctorAvailability.inConsultation.wire});
    }
  }

  @override
  Future<void> completeCurrent(String doctorId) async {
    final tokens = await _doctorTokens(doctorId);
    final target = QueueLogic.completeTarget(tokens);
    if (target == null) return;
    await _tokens.doc(target.id).update({
      'status': TokenStatus.completed.wire,
      'completedAt': FieldValue.serverTimestamp(),
    });
    await _revertDoctor(doctorId);
  }

  @override
  Future<void> skipCurrent(String doctorId) async {
    final tokens = await _doctorTokens(doctorId);
    final target = QueueLogic.skipTarget(tokens);
    if (target == null) return;

    if (target.skipCount == 0) {
      // First skip → auto re-queue at the BACK of Waiting (PRD §9).
      await _tokens.doc(target.id).update({
        'status': TokenStatus.waiting.wire,
        'skipCount': 1,
        'orderIndex': QueueLogic.backOrder(tokens),
        'calledAt': null,
      });
    } else {
      // Skipped a second time → No Show (terminal, PRD §9).
      await _tokens.doc(target.id).update({
        'status': TokenStatus.noShow.wire,
        'skipCount': target.skipCount + 1,
      });
    }
    await _revertDoctor(doctorId);
  }

  @override
  Future<void> recall(String tokenId) async {
    final snap = await _tokens.doc(tokenId).get();
    final t = QueueToken.fromMap(tokenId, snap.data() ?? {});
    if (t.status != TokenStatus.noShow && t.status != TokenStatus.skipped) {
      return;
    }
    final tokens = await _doctorTokens(t.doctorId);
    final front = QueueLogic.frontOrder(tokens);

    if (QueueLogic.currentCalled(tokens) != null) {
      // A patient is already Called — place the recalled patient at the FRONT
      // of Waiting so they're next, preserving the single-Called invariant
      // (this is what kept the doctor and reception views out of sync).
      await _tokens.doc(tokenId).update({
        'status': TokenStatus.waiting.wire,
        'orderIndex': front,
      });
    } else {
      // Recall straight to Called at the front (PRD §9).
      await _tokens.doc(tokenId).update({
        'status': TokenStatus.called.wire,
        'orderIndex': front,
        'calledAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Future<void> setDoctorAvailability(
      String doctorId, DoctorAvailability status) async {
    final update = <String, dynamic>{'availabilityStatus': status.wire};
    if (status.isManual) update['lastManualStatus'] = status.wire;
    await _doctors.doc(doctorId).update(update);
  }

  Future<void> _revertDoctor(String doctorId) async {
    final tokens = await _doctorTokens(doctorId);
    if (QueueLogic.currentInConsultation(tokens) != null) return;
    final snap = await _doctors.doc(doctorId).get();
    final d = Doctor.fromMap(doctorId, snap.data() ?? {});
    await _doctors
        .doc(doctorId)
        .update({'availabilityStatus': d.lastManualStatus.wire});
  }

  @override
  Future<List<QueueToken>> lookupByToken(String input) async {
    final number = int.tryParse(input.replaceAll(RegExp(r'\D'), ''));
    if (number == null) return [];
    return (await _todayTokens())
        .where((t) => t.tokenNumber == number && t.status.isActive)
        .toList();
  }

  @override
  Future<List<QueueToken>> lookupByPhone(String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return [];
    return (await _todayTokens())
        .where((t) =>
            t.status.isActive &&
            t.phone.replaceAll(RegExp(r'\D'), '') == digits)
        .toList();
  }

  @override
  Future<DailyReport> todayReport() async {
    final list = await _todayTokens();
    final completed =
        list.where((t) => t.status == TokenStatus.completed).toList();
    final skippedNoShow = list
        .where((t) =>
            t.status == TokenStatus.skipped || t.status == TokenStatus.noShow)
        .length;
    final avg = completed.isEmpty
        ? 0
        : (completed
                    .map((t) => t.completedAt != null
                        ? t.completedAt!.difference(t.createdAt).inMinutes
                        : AppConfig.defaultAverageConsultationMinutes)
                    .fold<int>(0, (a, b) => a + b) /
                completed.length)
            .round();
    return DailyReport(
      date: DayKey.today(),
      totalPatients:
          list.where((t) => t.status != TokenStatus.cancelled).length,
      completed: completed.length,
      skippedOrNoShow: skippedNoShow,
      averageWaitMinutes: avg,
    );
  }
}
