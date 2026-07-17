/// Global app configuration and constants.
///
/// ClinicFlow uses **Firebase Authentication + Cloud Firestore** as its single
/// source of truth. All data (staff, doctors, tokens, settings, history) is
/// persisted to the clinic's Firebase project — there is no local/offline data
/// store. Configure the project via `flutter run` after attaching Firebase
/// (see FIREBASE_SETUP.md).
class AppConfig {
  const AppConfig._();

  static const String appName = 'ClinicFlow';
  static const String tagline = 'Smart Queue. Better Care.';
  static const String appVersion = 'v1.0.0';

  /// Fallback average consultation time (minutes) for the estimated-wait
  /// formula when the `settings/clinic` document has no value (PRD §11).
  static const int defaultAverageConsultationMinutes = 8;
}
