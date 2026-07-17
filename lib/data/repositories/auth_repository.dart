import '../models/app_user.dart';
import '../models/token_status.dart';

/// Backend-agnostic authentication contract (PRD §7). Self sign-up is disabled
/// — only an Admin creates staff accounts.
abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  AppUser? get currentUser;

  Future<AppUser> signIn({required String email, required String password});
  Future<void> signOut();

  /// Admin-only: create a Doctor or Receptionist account (PRD §7, §6).
  Future<AppUser> createStaff({
    required String name,
    required String email,
    required String password,
    required UserRole role,
    String? specialty,
  });

  /// All staff accounts (Admin management view).
  Stream<List<AppUser>> watchStaff();
}

/// Friendly auth failure surfaced to the UI.
class AuthFailure implements Exception {
  final String message;
  AuthFailure(this.message);
  @override
  String toString() => message;
}
