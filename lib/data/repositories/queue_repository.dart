import '../models/clinic_settings.dart';
import '../models/doctor.dart';
import '../models/token.dart';
import '../models/token_status.dart';

/// Backend contract for the queue domain, implemented by
/// FirestoreQueueRepository (Cloud Firestore). The UI depends only on this
/// interface so the backend stays swappable.
abstract class QueueRepository {
  /// Ensures the daily reset has run for today: archives yesterday's tokens
  /// and restarts the token sequence at D-001 (PRD §14). Safe to call on every
  /// app launch — it is a no-op if a reset already happened today.
  Future<void> ensureDailyReset();

  // ---- Real-time reads ----

  /// All of today's tokens (reception / admin views).
  Stream<List<QueueToken>> watchTodayTokens();

  /// Active tokens for one doctor's queue (doctor dashboard, PRD §8).
  Stream<List<QueueToken>> watchDoctorQueue(String doctorId);

  Stream<List<Doctor>> watchDoctors();

  Stream<ClinicSettings> watchSettings();

  /// Update clinic settings (clinic name, average consultation minutes).
  Future<void> updateSettings(ClinicSettings settings);

  // ---- Reception actions ----

  /// Creates a token with a duplicate-phone guard and a transactional,
  /// non-duplicate daily sequence number (PRD §8). Throws [DuplicateTokenError]
  /// when the phone already has an active token today.
  Future<QueueToken> createToken({
    required String patientName,
    required String phone,
    required String doctorId,
  });

  /// Edit name/phone — allowed only while Waiting (PRD §10).
  Future<void> editTokenPatient(String tokenId,
      {required String patientName, required String phone});

  /// Soft-cancel (no hard delete, PRD §10).
  Future<void> cancelToken(String tokenId);

  /// Restore a Cancelled / No Show token to Waiting, same day (PRD §10).
  Future<void> restoreToken(String tokenId);

  // ---- Doctor actions (state machine, PRD §9) ----

  Future<void> advanceNext(String doctorId);
  Future<void> completeCurrent(String doctorId);
  Future<void> skipCurrent(String doctorId);
  Future<void> recall(String tokenId);
  Future<void> setDoctorAvailability(String doctorId, DoctorAvailability status);

  // ---- Patient lookup (no login, PRD §13) ----

  Future<List<QueueToken>> lookupByToken(String tokenDisplayOrNumber);
  Future<List<QueueToken>> lookupByPhone(String phone);

  // ---- Reports (PRD §20) ----

  Future<DailyReport> todayReport();
}

/// Raised when a phone already has an active token for today.
class DuplicateTokenError implements Exception {
  final QueueToken existing;
  DuplicateTokenError(this.existing);
  @override
  String toString() =>
      'This phone already has active token ${existing.display} today.';
}
