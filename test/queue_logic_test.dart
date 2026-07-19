import 'package:clinicflow/data/models/token.dart';
import 'package:clinicflow/data/models/token_status.dart';
import 'package:clinicflow/data/repositories/queue_logic.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit tests for the pure queue state machine (PRD §8–§11). Queue position is
/// driven by orderIndex, so "front" and "back" are real and testable.
QueueToken tok(
  int n,
  TokenStatus s, {
  int skip = 0,
  double? order,
  String doctor = 'doc_a',
}) {
  return QueueToken(
    id: 't$n',
    tokenNumber: n,
    patientName: 'P$n',
    phone: '90000000$n',
    doctorId: doctor,
    doctorName: 'Dr. A',
    status: s,
    createdAt: DateTime(2026, 7, 18, 9, n),
    date: '2026-07-18',
    skipCount: skip,
    orderIndex: order ?? n.toDouble(),
  );
}

void main() {
  group('ordering (PRD §8)', () {
    test('waiting queue is ordered by orderIndex, not token number', () {
      final q = [
        tok(1, TokenStatus.waiting, order: 30), // arrived first but re-queued
        tok(2, TokenStatus.waiting, order: 10),
        tok(3, TokenStatus.waiting, order: 20),
      ];
      final ordered =
          QueueLogic.waitingQueue(q).map((t) => t.tokenNumber).toList();
      expect(ordered, [2, 3, 1]);
      expect(QueueLogic.frontWaiting(q)!.tokenNumber, 2);
    });

    test('backOrder places after everyone; frontOrder before everyone', () {
      final q = [
        tok(1, TokenStatus.waiting, order: 5),
        tok(2, TokenStatus.called, order: 8),
      ];
      expect(QueueLogic.backOrder(q), greaterThan(8));
      expect(QueueLogic.frontOrder(q), lessThan(5));
    });
  });

  group('nextAction — single-active invariant (PRD §9)', () {
    test('front Waiting (lowest orderIndex) is Called when nobody is Called', () {
      final q = [
        tok(3, TokenStatus.waiting, order: 3),
        tok(5, TokenStatus.waiting, order: 1), // re-queued? no — lower order
      ];
      final a = QueueLogic.nextAction(q)!;
      expect(a.token.tokenNumber, 5);
      expect(a.to, TokenStatus.called);
    });

    test('Called → In Consultation when the room is free', () {
      final q = [tok(3, TokenStatus.called), tok(5, TokenStatus.waiting)];
      final a = QueueLogic.nextAction(q)!;
      expect(a.to, TokenStatus.inConsultation);
    });

    test('a new Waiting is Called while one patient is In Consultation', () {
      final q = [
        tok(3, TokenStatus.inConsultation),
        tok(5, TokenStatus.waiting),
      ];
      final a = QueueLogic.nextAction(q)!;
      expect(a.token.tokenNumber, 5);
      expect(a.to, TokenStatus.called);
    });

    test('disabled when both In-Consultation and Called already exist', () {
      final q = [tok(3, TokenStatus.inConsultation), tok(4, TokenStatus.called)];
      expect(QueueLogic.nextAction(q), isNull);
    });
  });

  group('skip / complete targets', () {
    test('skip targets In-Consultation over Called', () {
      final q = [tok(3, TokenStatus.inConsultation), tok(4, TokenStatus.called)];
      expect(QueueLogic.skipTarget(q)!.tokenNumber, 3);
    });

    test('complete targets the In-Consultation patient', () {
      final q = [tok(3, TokenStatus.inConsultation), tok(4, TokenStatus.called)];
      expect(QueueLogic.completeTarget(q)!.tokenNumber, 3);
    });
  });

  group('estimated wait & position (PRD §11, §8)', () {
    test('waitingAhead counts only lower orderIndex Waiting, same doctor', () {
      final target = tok(7, TokenStatus.waiting, order: 7);
      final q = [
        tok(3, TokenStatus.waiting, order: 3),
        tok(5, TokenStatus.completed, order: 5), // not waiting → ignored
        tok(6, TokenStatus.waiting, order: 6),
        target,
        tok(9, TokenStatus.waiting, order: 9), // behind → ignored
      ];
      expect(QueueLogic.waitingAhead(q, target), 2);
      expect(
        QueueLogic.estimatedWaitMinutes(
            doctorTokens: q, forToken: target, averageConsultationMinutes: 8),
        16,
      );
    });

    test('a re-queued patient (high orderIndex) is last in position', () {
      final requeued = tok(1, TokenStatus.waiting, order: 99); // skipped → back
      final q = [
        tok(2, TokenStatus.waiting, order: 2),
        tok(3, TokenStatus.waiting, order: 3),
        requeued,
      ];
      final p = QueueLogic.patientPosition(q, requeued);
      expect(p.position, 3);
      expect(p.total, 3);
    });
  });
}
