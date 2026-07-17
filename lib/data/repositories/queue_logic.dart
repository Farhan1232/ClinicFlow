import '../models/token.dart';
import '../models/token_status.dart';

/// Pure, backend-independent queue rules (PRD §9, §11). Keeping the state
/// machine here keeps the transition logic consistent and unit-testable in
/// isolation from Firestore.
class QueueLogic {
  const QueueLogic._();

  /// Estimated wait for a waiting token = avg consult × waiting-ahead for the
  /// SAME doctor (PRD §11).
  static int estimatedWaitMinutes({
    required List<QueueToken> doctorTokens,
    required QueueToken forToken,
    required int averageConsultationMinutes,
  }) {
    final ahead = waitingAhead(doctorTokens, forToken);
    return ahead * averageConsultationMinutes;
  }

  /// Number of Waiting patients ahead of [forToken] in the same doctor's queue
  /// (ordered by token number).
  static int waitingAhead(List<QueueToken> doctorTokens, QueueToken forToken) {
    return doctorTokens
        .where((t) =>
            t.status == TokenStatus.waiting &&
            t.tokenNumber < forToken.tokenNumber)
        .length;
  }

  /// Position of [forToken] among the same doctor's Waiting patients (1-based)
  /// and the total waiting count (PRD §8 — per-doctor, not clinic-wide).
  static ({int position, int total}) patientPosition(
      List<QueueToken> doctorTokens, QueueToken forToken) {
    final waiting = doctorTokens
        .where((t) => t.status == TokenStatus.waiting)
        .toList()
      ..sort((a, b) => a.tokenNumber.compareTo(b.tokenNumber));
    final total = waiting.length;
    final idx = waiting.indexWhere((t) => t.id == forToken.id);
    return (position: idx >= 0 ? idx + 1 : total, total: total);
  }

  static QueueToken? currentInConsultation(List<QueueToken> doctorTokens) =>
      _firstOrNull(doctorTokens
          .where((t) => t.status == TokenStatus.inConsultation));

  static QueueToken? currentCalled(List<QueueToken> doctorTokens) =>
      _firstOrNull(
          doctorTokens.where((t) => t.status == TokenStatus.called));

  static QueueToken? frontWaiting(List<QueueToken> doctorTokens) {
    final waiting = doctorTokens
        .where((t) => t.status == TokenStatus.waiting)
        .toList()
      ..sort((a, b) => a.tokenNumber.compareTo(b.tokenNumber));
    return waiting.isEmpty ? null : waiting.first;
  }

  /// Which token (if any) the **Next** button would advance, and to what
  /// status. Enforces at most one Called and one In-Consultation patient.
  /// Returns null when Next should be disabled (PRD §9).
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

  /// Resolve a Skip: first skip → Skipped; second → No Show (terminal).
  static QueueToken applySkip(QueueToken t) {
    final newCount = t.skipCount + 1;
    return t.copyWith(
      status: newCount >= 2 ? TokenStatus.noShow : TokenStatus.skipped,
      skipCount: newCount,
    );
  }

  static T? _firstOrNull<T>(Iterable<T> it) =>
      it.isEmpty ? null : it.first;
}
