import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/app_user.dart';
import '../data/models/clinic_settings.dart';
import '../data/models/doctor.dart';
import '../data/models/token.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/firebase_auth_repository.dart';
import '../data/repositories/firestore_queue_repository.dart';
import '../data/repositories/queue_repository.dart';

/// Firebase-backed repositories. The UI depends only on the interfaces
/// (`AuthRepository`, `QueueRepository`), so implementations stay swappable.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository(
      FirebaseAuth.instance, FirebaseFirestore.instance);
});

final queueRepositoryProvider = Provider<QueueRepository>((ref) {
  return FirestoreQueueRepository(FirebaseFirestore.instance);
});

/// Current signed-in staff profile (null when logged out / patient flow).
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges();
});

/// All of today's tokens (reception / admin).
final todayTokensProvider = StreamProvider<List<QueueToken>>((ref) {
  return ref.watch(queueRepositoryProvider).watchTodayTokens();
});

/// One doctor's queue.
final doctorQueueProvider =
    StreamProvider.family<List<QueueToken>, String>((ref, doctorId) {
  return ref.watch(queueRepositoryProvider).watchDoctorQueue(doctorId);
});

final doctorsProvider = StreamProvider<List<Doctor>>((ref) {
  return ref.watch(queueRepositoryProvider).watchDoctors();
});

final settingsProvider = StreamProvider<ClinicSettings>((ref) {
  return ref.watch(queueRepositoryProvider).watchSettings();
});

final staffProvider = StreamProvider<List<AppUser>>((ref) {
  return ref.watch(authRepositoryProvider).watchStaff();
});

/// Online/offline signal for the [OfflineBanner] (PRD §15). Derived from
/// Firestore snapshot metadata: data served purely from cache (with no pending
/// writes) means there is no live connection to the backend.
final connectivityProvider = StreamProvider<bool>((ref) async* {
  yield true;
  await for (final snap in FirebaseFirestore.instance
      .collection('settings')
      .doc('_meta')
      .snapshots(includeMetadataChanges: true)) {
    yield !(snap.metadata.isFromCache && !snap.metadata.hasPendingWrites);
  }
});
