import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/app_user.dart';
import '../models/token_status.dart';
import 'auth_repository.dart';

/// Real Firebase Authentication + Firestore `users` profile (PRD §7).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AppUser? _cachedProfile;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');
  CollectionReference<Map<String, dynamic>> get _doctors =>
      _db.collection('doctors');

  @override
  AppUser? get currentUser => _cachedProfile;

  @override
  Stream<AppUser?> authStateChanges() {
    return _auth.authStateChanges().asyncMap((user) async {
      if (user == null) {
        _cachedProfile = null;
        return null;
      }
      final profile = await _loadProfile(user.uid);
      _cachedProfile = profile;
      return profile;
    });
  }

  Future<AppUser?> _loadProfile(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(uid, doc.data()!);
  }

  @override
  Future<AppUser> signIn(
      {required String email, required String password}) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      final profile = await _loadProfile(cred.user!.uid);
      if (profile == null) {
        throw AuthFailure('No staff profile found for this account.');
      }
      _cachedProfile = profile;
      return profile;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapError(e.code));
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<AppUser> createStaff({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? specialty,
  }) async {
    // Use a temporary secondary FirebaseApp so creating the account does not
    // sign the Admin out of the primary session.
    FirebaseApp? secondary;
    try {
      secondary = await Firebase.initializeApp(
        name: 'staffCreator',
        options: Firebase.app().options,
      );
      final secondaryAuth = FirebaseAuth.instanceFor(app: secondary);
      final cred = await secondaryAuth.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      final uid = cred.user!.uid;

      String? doctorId;
      if (role == UserRole.doctor) {
        doctorId = uid;
        await _doctors.doc(doctorId).set({
          'name': name.trim(),
          'specialty': specialty ?? '',
          'availabilityStatus': DoctorAvailability.offline.wire,
          'lastManualStatus': DoctorAvailability.available.wire,
        });
      }

      final user = AppUser(
        uid: uid,
        name: name.trim(),
        email: email.trim(),
        role: role,
        doctorId: doctorId,
      );
      await _users.doc(uid).set(user.toMap());
      await secondaryAuth.signOut();
      return user;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapError(e.code));
    } finally {
      await secondary?.delete();
    }
  }

  @override
  Stream<List<AppUser>> watchStaff() {
    return _users.snapshots().map((snap) =>
        snap.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList());
  }

  String _mapError(String code) => switch (code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          'Invalid email or password.',
        'invalid-email' => 'That email address is not valid.',
        'email-already-in-use' =>
          'An account with this email already exists.',
        'weak-password' => 'Password should be at least 6 characters.',
        'network-request-failed' =>
          'Network error. Check your connection and try again.',
        _ => 'Authentication failed ($code).',
      };
}
