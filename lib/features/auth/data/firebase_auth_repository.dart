import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/firebase_config.dart';
import '../domain/app_user.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  Future<void>? _googleInitialization;

  @override
  bool get isConfigured => true;

  @override
  AppUser? get currentUser => _mapUser(_auth.currentUser);

  @override
  Stream<AppUser?> get authStateChanges =>
      _auth.authStateChanges().map(_mapUser);

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _requireUser(result.user);
  }

  @override
  Future<AppUser> createAccount(String email, String password) async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    return _requireUser(result.user);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email.trim());

  @override
  Future<AppUser> signInWithGoogle() async {
    if (kIsWeb) {
      final result = await _auth.signInWithPopup(GoogleAuthProvider());
      return _requireUser(result.user);
    }

    _googleInitialization ??= GoogleSignIn.instance.initialize(
      serverClientId: FirebaseConfig.googleWebClientId.isEmpty
          ? null
          : FirebaseConfig.googleWebClientId,
      clientId: FirebaseConfig.googleIosClientId.isEmpty
          ? null
          : FirebaseConfig.googleIosClientId,
    );
    await _googleInitialization;
    final account = await GoogleSignIn.instance.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    final result = await _auth.signInWithCredential(credential);
    return _requireUser(result.user);
  }

  @override
  Future<void> signOut() async {
    if (!kIsWeb && _googleInitialization != null) {
      await GoogleSignIn.instance.signOut();
    }
    await _auth.signOut();
  }

  AppUser _requireUser(User? user) {
    if (user == null) {
      throw StateError('Firebase no devolvió un usuario autenticado.');
    }
    return _mapUser(user)!;
  }

  AppUser? _mapUser(User? user) {
    if (user == null) return null;
    return AppUser(
      id: user.uid,
      email: user.email ?? '',
      displayName: user.displayName,
    );
  }
}
