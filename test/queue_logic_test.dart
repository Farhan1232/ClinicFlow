import 'package:clinicflow/data/models/token.dart';
import 'package:clinicflow/data/models/token_status.dart';
import 'package:clinicflow/data/repositories/queue_logic.dart';
import 'package:flutter_test/flutter_test.dart';

/// Unit tests for the pure queue state machine (PRD §9, §11). No backend, no
/// sample data — just the transition/derivation rules used by Firestore.
QueueToken tok(int n, TokenStatus s, {int skip = 0, String doctor = 'doc_a'}) {
  return QueueToken(
    id: 't$n',
    tokenNumber: n,
    patientName: 'P$n',
    phone: '90000000$n',
    doctorId: doctor,
    doctorName: 'Dr. A',
    status: s,
    createdAt: DateTime(2026, 7, 16, 9, n),
    date: '2026-07-16',
    skipCount: skip,
  );
}

void main() {
  group('nextAction (PRD §9)', () {
    test('front Waiting is Called when nobody is Called/In-Consultation', () {
      final q = [tok(3, TokenStatus.waiting), tok(5, TokenStatus.waiting)];
      final a = QueueLogic.nextAction(q)!;
      expect(a.token.tokenNumber, 3); // lowest number = front
      expect(a.to, TokenStatus.called);
    });

    test('Called is promoted to In Consultation when the room is free', () {
      final q = [tok(3, TokenStatus.called), tok(5, TokenStatus.waiting)];
      final a = QueueLogic.nextAction(q)!;
      expect(a.token.tokenNumber, 3);
      expect(a.to, TokenStatus.inConsultation);
    });

    test('a new Waiting is Called while one patient is In Consultation', () {
      final q = [tok(3, TokenStatus.inConsultation), tok(5, TokenStatus.waiting)];
      final a = QueueLogic.nextAction(q)!;
      expect(a.token.tokenNumber, 5);
      expect(a.to, TokenStatus.called);
    });

    test('disabled when both In-Consultation and Called already exist', () {
      final q = [tok(3, TokenStatus.inConsultation), tok(4, TokenStatus.called)];
      expect(QueueLogic.nextAction(q), isNull);
    });

    test('disabled when nobody is eligible', () {
      final q = [tok(3, TokenStatus.completed)];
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

  group('applySkip: Skip → Skipped → No Show (PRD §9)', () {
    test('first skip → Skipped', () {
      final r = QueueLogic.applySkip(tok(3, TokenStatus.called, skip: 0));
      expect(r.status, TokenStatus.skipped);
      expect(r.skipCount, 1);
    });

    test('second skip → No Show (terminal)', () {
      final r = QueueLogic.applySkip(tok(3, TokenStatus.called, skip: 1));
      expect(r.status, TokenStatus.noShow);
      expect(r.skipCount, 2);
    });
  });

  group('estimated wait & position (PRD §11, §8)', () {
    test('waitingAhead counts only lower-numbered Waiting, same doctor', () {
      final target = tok(7, TokenStatus.waiting);
      final q = [
        tok(3, TokenStatus.waiting),
        tok(5, TokenStatus.completed), // not waiting → ignored
        tok(6, TokenStatus.waiting),
        target,
        tok(9, TokenStatus.waiting), // behind → ignored
      ];
      expect(QueueLogic.waitingAhead(q, target), 2);
      expect(
        QueueLogic.estimatedWaitMinutes(
            doctorTokens: q, forToken: target, averageConsultationMinutes: 8),
        16, // 2 ahead × 8 min
      );
    });

    test('patientPosition is 1-based among Waiting patients', () {
      final target = tok(7, TokenStatus.waiting);
      final q = [tok(3, TokenStatus.waiting), tok(6, TokenStatus.waiting), target];
      final p = QueueLogic.patientPosition(q, target);
      expect(p.position, 3);
      expect(p.total, 3);
    });
  });
}
