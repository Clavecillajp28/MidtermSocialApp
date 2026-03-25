// ─────────────────────────────────────────────────────────────
// lib/services/auth_service.dart
//
// CHANGES (spec #4):
//   • signOut() is unchanged — the auth stream in main.dart
//     handles navigation to LoginScreen automatically.
//   • All existing sign-in / sign-up logic preserved.
// ─────────────────────────────────────────────────────────────

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth      _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db   = FirebaseFirestore.instance;

  // ── Sign Up ─────────────────────────────────────────────────
  Future<String?> signUp({
    required String username,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email:    email.trim().toLowerCase(),
        password: password.trim(),
      );

      // Create user document in Firestore
      await _db.collection('users').doc(credential.user!.uid).set({
        'uid':         credential.user!.uid,
        'username':    username.trim(),
        'email':       email.trim().toLowerCase(),
        'bio':         '',
        'photoUrl':    '',
        'postsCount':  0,
        'totalReacts': 0,
        'circle':      [],
        'createdAt':   FieldValue.serverTimestamp(),
      });

      return null; // No error
    } on FirebaseAuthException catch (e) {
      return _authErrorMessage(e.code);
    } catch (e) {
      return 'An unexpected error occurred. Please try again.';
    }
  }

  // ── Sign In ─────────────────────────────────────────────────
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email:    email.trim().toLowerCase(),
        password: password.trim(),
      );
      return null; // No error
    } on FirebaseAuthException catch (e) {
      return _authErrorMessage(e.code);
    } catch (e) {
      return 'An unexpected error occurred. Please try again.';
    }
  }

  // ── Sign Out (SPEC #4) ───────────────────────────────────────
  // Navigation is handled by the StreamBuilder in main.dart —
  // signing out triggers authStateChanges which routes to LoginScreen.
  Future<void> signOut() async {
    await _auth.signOut();
  }

  // ── Current User ────────────────────────────────────────────
  User? get currentUser => _auth.currentUser;

  // ── Auth state stream ────────────────────────────────────────
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // ── Friendly error messages ─────────────────────────────────
  String _authErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Password must be at least 6 characters.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }
}