import '../models/token.dart';
import '../models/token_status.dart';

/// Pure, backend-independent queue rules (PRD §8–§11). Keeping the state
/// machine here makes the transitions consistent and unit-testable in
/// isolation from Firestore.
///
/// Queue position is driven by [QueueToken.orderIndex] (lower = nearer the
/// front), NOT the token number — so a re-queued (Skip) or restored patient
/// really moves to the back, and a recalled patient moves to the front, per
/// the PRD.
class QueueLogic {
  const QueueLogic._();

  /// Waiting patients for one doctor, ordered front → back.
  static List<QueueToken> waitingQueue(List<QueueToken> doctorTokens) {
    final w =
        doctorTokens.where((t) => t.status == TokenStatus.waiting).toList()
          ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex));
    return w;
  }

  /// Estimated wait for a waiting token = avg consult × waiting-ahead for the
  /// SAME doctor (PRD §11).
  static int estimatedWaitMinutes({
    required List<QueueToken> doctorTokens,
    required QueueToken forToken,
    required int averageConsultationMinutes,
  }) {
    return waitingAhead(doctorTokens, forToken) * averageConsultationMinutes;
  }

  /// Number of Waiting patients ahead of [forToken] in the same doctor's queue.
  static int waitingAhead(List<QueueToken> doctorTokens, QueueToken forToken) {
    return doctorTokens
        .where((t) =>
            t.status == TokenStatus.waiting &&
            t.orderIndex < forToken.orderIndex)
        .length;
  }

  /// Position of [forToken] among the same doctor's Waiting patients (1-based)
  /// and the total waiting count (PRD §8 — per-doctor, not clinic-wide).
  static ({int position, int total}) patientPosition(
      List<QueueToken> doctorTokens, QueueToken forToken) {
    final waiting = waitingQueue(doctorTokens);
    final idx = waiting.indexWhere((t) => t.id == forToken.id);
    return (position: idx >= 0 ? idx + 1 : waiting.length, total: waiting.length);
  }

  static QueueToken? currentInConsultation(List<QueueToken> doctorTokens) =>
      _firstOrNull(
          doctorTokens.where((t) => t.status == TokenStatus.inConsultation));

  static QueueToken? currentCalled(List<QueueToken> doctorTokens) =>
      _firstOrNull(doctorTokens.where((t) => t.status == TokenStatus.called));

  static QueueToken? frontWaiting(List<QueueToken> doctorTokens) =>
      _firstOrNull(waitingQueue(doctorTokens));

  /// Order value that places a token at the BACK of the doctor's queue
  /// (used by first Skip and Restore — PRD §9, §10).
  static double backOrder(List<QueueToken> doctorTokens) {
    if (doctorTokens.isEmpty) return 1;
    final max = doctorTokens
        .map((t) => t.orderIndex)
        .reduce((a, b) => a > b ? a : b);
    return max + 1;
  }

  /// Order value that places a token at the FRONT of the doctor's queue
  /// (used by Recall — PRD §9).
  static double frontOrder(List<QueueToken> doctorTokens) {
    if (doctorTokens.isEmpty) return 0;
    final min = doctorTokens
        .map((t) => t.orderIndex)
        .reduce((a, b) => a < b ? a : b);
    return min - 1;
  }

  /// Which token (if any) the **Next** button advances, and to what status.
  /// Enforces at most one Called and one In-Consultation patient per doctor —
  /// the single-active invariant that keeps every view consistent. Returns
  /// null when Next should be disabled (PRD §9).
  static ({QueueToken token, TokenStatus to})? nextAction(
      List<QueueToken> doctorTokens) {
    final inConsult = currentInConsultation(doctorTokens);
    final called = currentCalled(doctorTokens);

    // Promote Called → In Consultation, but only if the room is free.
    if (called != null && inConsult == null) {
      return (token: called, to: TokenStatus.inConsultation);
    }
    // Otherwise call the next waiting patient, but only if none is Called yet.
    if (called == null) {
      final front = frontWaiting(doctorTokens);
      if (front != null) {
        return (token: front, to: TokenStatus.called);
      }
    }
    return null;
  }

  /// The token the **Skip** button acts on: the In-Consultation patient if
  /// present, else the Called patient (PRD §9).
  static QueueToken? skipTarget(List<QueueToken> doctorTokens) =>
      currentInConsultation(doctorTokens) ?? currentCalled(doctorTokens);

  /// The token **Complete** acts on: the In-Consultation patient.
  static QueueToken? completeTarget(List<QueueToken> doctorTokens) =>
      currentInConsultation(doctorTokens);

  static T? _firstOrNull<T>(Iterable<T> it) => it.isEmpty ? null : it.first;
}
