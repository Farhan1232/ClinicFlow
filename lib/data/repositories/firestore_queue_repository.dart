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

/// Real Cloud Firestore backend (PRD §17). Real-time reads use `snapshots()`;
/// the daily token sequence is generated inside a transaction so concurrent
/// receptionists can never mint duplicate numbers (PRD §8).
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
            _db.collection('history').doc(lastReset).collection('tokens').doc(d.id),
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

  @override
  Stream<List<QueueToken>> watchTodayTokens() {
    return _tokens.where('date', isEqualTo: DayKey.today()).snapshots().map(
        (snap) => (snap.docs
            .map((d) => QueueToken.fromMap(d.id, d.data()))
            .toList())
          ..sort((a, b) => a.tokenNumber.compareTo(b.tokenNumber)));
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

  @override
  Future<QueueToken> createToken({
    required String patientName,
    required String phone,
    required String doctorId,
  }) async {
    final today = DayKey.today();

    // Duplicate-phone guard (PRD §8).
    final dupSnap =
        await _tokens.where('date', isEqualTo: today).where('phone', isEqualTo: phone.trim()).get();
    final active = dupSnap.docs
        .map((d) => QueueToken.fromMap(d.id, d.data()))
        .where((t) => t.status.isActive)
        .toList();
    if (active.isNotEmpty) {
      throw DuplicateTokenError(active.first);
    }

    final doctorSnap = await _doctors.doc(doctorId).get();
    final doctorName = doctorSnap.data()?['name'] as String? ?? 'Unknown';

    // Transactionally allocate the next sequence number (PRD §8).
    final newRef = _tokens.doc();
    final token = await _db.runTransaction<QueueToken>((tx) async {
      final meta = await tx.get(_metaDoc);
      final data = meta.data();
      final storedDay = data?['lastResetDate'] as String?;
      final counter =
          (storedDay == today) ? ((data?['counter'] as num?)?.toInt() ?? 0) : 0;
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
      );
      tx.set(newRef, {
        ...t.toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return t;
    });
    return token;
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
    await _tokens.doc(tokenId).update({
      'status': TokenStatus.waiting.wire,
      'skipCount': 0,
    });
  }

  Future<List<QueueToken>> _doctorTokens(String doctorId) async {
    final snap = await _tokens
        .where('date', isEqualTo: DayKey.today())
        .where('doctorId', isEqualTo: doctorId)
        .get();
    return snap.docs.map((d) => QueueToken.fromMap(d.id, d.data())).toList();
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
      await _doctors
          .doc(doctorId)
          .update({'availabilityStatus': DoctorAvailability.inConsultation.wire});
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
    final updated = QueueLogic.applySkip(target);
    await _tokens.doc(target.id).update({
      'status': updated.status.wire,
      'skipCount': updated.skipCount,
    });
    await _revertDoctor(doctorId);
  }

  @override
  Future<void> recall(String tokenId) async {
    final snap = await _tokens.doc(tokenId).get();
    final t = QueueToken.fromMap(tokenId, snap.data() ?? {});
    if (t.status != TokenStatus.skipped && t.status != TokenStatus.noShow) {
      return;
    }
    await _tokens.doc(tokenId).update({
      'status': TokenStatus.called.wire,
      'calledAt': FieldValue.serverTimestamp(),
    });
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
    final digits = input.replaceAll(RegExp(r'\D'), '');
    final number = int.tryParse(digits);
    if (number == null) return [];
    final snap = await _tokens
        .where('date', isEqualTo: DayKey.today())
        .where('tokenNumber', isEqualTo: number)
        .get();
    return snap.docs
        .map((d) => QueueToken.fromMap(d.id, d.data()))
        .where((t) => t.status.isActive)
        .toList();
  }

  @override
  Future<List<QueueToken>> lookupByPhone(String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return [];
    final snap = await _tokens
        .where('date', isEqualTo: DayKey.today())
        .where('phone', isEqualTo: digits)
        .get();
    return snap.docs
        .map((d) => QueueToken.fromMap(d.id, d.data()))
        .where((t) => t.status.isActive)
        .toList();
  }

  @override
  Future<DailyReport> todayReport() async {
    final snap =
        await _tokens.where('date', isEqualTo: DayKey.today()).get();
    final list = snap.docs.map((d) => QueueToken.fromMap(d.id, d.data()));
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
