import '../domain/app_user.dart';

abstract interface class AuthRepository {
  bool get isConfigured;

  AppUser? get currentUser;

  Stream<AppUser?> get authStateChanges;

  Future<AppUser> signInWithEmail(String email, String password);

  Future<AppUser> createAccount(String email, String password);

  Future<void> sendPasswordResetEmail(String email);

  Future<AppUser> signInWithGoogle();

  Future<void> signOut();
}
