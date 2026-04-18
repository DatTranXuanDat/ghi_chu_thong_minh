// lib/services/auth_service.dart

import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import 'local_storage_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final LocalStorageService _local = LocalStorageService();

  // Stream of auth state changes
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Current firebase user
  User? get currentUser => _auth.currentUser;

  // ─── Register ──────────────────────────────────────────────
  Future<UserModel?> register({
    required String email,
    required String password,
    required String displayName,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await cred.user!.updateDisplayName(displayName);
    await cred.user!.reload();

    final user = UserModel(
      uid: cred.user!.uid,
      email: email,
      displayName: displayName,
    );
    await _local.saveUser(user);
    return user;
  }

  // ─── Login ─────────────────────────────────────────────────
  Future<UserModel?> login({
    required String email,
    required String password,
  }) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = UserModel(
      uid: cred.user!.uid,
      email: cred.user!.email ?? email,
      displayName: cred.user!.displayName ?? email.split('@').first,
      photoURL: cred.user!.photoURL,
    );
    await _local.saveUser(user);
    return user;
  }

  // ─── Logout ────────────────────────────────────────────────
  Future<void> logout() async {
    await _auth.signOut();
    await _local.clearUser();
  }

  // ─── Reset password ────────────────────────────────────────
  Future<void> sendPasswordResetEmail(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  // ─── Get cached user ───────────────────────────────────────
  Future<UserModel?> getCachedUser() => _local.loadUser();
}