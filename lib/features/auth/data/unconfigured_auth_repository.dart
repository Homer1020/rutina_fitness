import '../domain/app_user.dart';
import 'auth_repository.dart';

class UnconfiguredAuthRepository implements AuthRepository {
  static const message =
      'Configura Firebase para habilitar el acceso. Consulta README.md.';

  @override
  bool get isConfigured => false;

  @override
  AppUser? get currentUser => null;

  @override
  Stream<AppUser?> get authStateChanges => const Stream.empty();

  @override
  Future<AppUser> signInWithEmail(String email, String password) =>
      Future.error(StateError(message));

  @override
  Future<AppUser> createAccount(String email, String password) =>
      Future.error(StateError(message));

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      Future.error(StateError(message));

  @override
  Future<AppUser> signInWithGoogle() => Future.error(StateError(message));

  @override
  Future<void> signOut() => Future.error(StateError(message));
}
