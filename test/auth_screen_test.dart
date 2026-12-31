import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rutina_fitness/app/rutina_fitness_app.dart';
import 'package:rutina_fitness/features/auth/auth_providers.dart';
import 'package:rutina_fitness/features/auth/data/auth_repository.dart';
import 'package:rutina_fitness/features/auth/domain/app_user.dart';

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('shows setup instructions when Firebase is not configured', (
    tester,
  ) async {
    _setLargeTestView(tester);
    await tester.pumpWidget(const ProviderScope(child: RutinaFitnessApp()));

    expect(find.byKey(const Key('firebase-setup-notice')), findsOneWidget);
    expect(find.textContaining('Configura Firebase'), findsOneWidget);
  });

  testWidgets('validates email before calling the repository', (tester) async {
    _setLargeTestView(tester);
    final repository = _TestAuthRepository();
    addTearDown(repository.close);
    await tester.pumpWidget(_appWith(repository));

    await tester.enterText(find.byKey(const Key('auth-email')), 'no-es-correo');
    await tester.enterText(find.byKey(const Key('auth-password')), 'clave');
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Escribe un correo válido.'), findsOneWidget);
    expect(repository.signInCalls, 0);
  });

  testWidgets('signs in and returns to the auth screen after sign out', (
    tester,
  ) async {
    _setLargeTestView(tester);
    final repository = _TestAuthRepository();
    addTearDown(repository.close);
    await tester.pumpWidget(_appWith(repository));

    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'ana@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password')),
      'clave-segura',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Empieza por un objetivo'), findsOneWidget);
    expect(repository.signInCalls, 1);

    await tester.tap(find.byTooltip('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth-email')), findsOneWidget);
  });

  testWidgets('requires matching passwords when creating an account', (
    tester,
  ) async {
    _setLargeTestView(tester);
    final repository = _TestAuthRepository();
    addTearDown(repository.close);
    await tester.pumpWidget(_appWith(repository));

    await tester.tap(find.text('¿No tienes cuenta? Regístrate'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'ana@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password')),
      'clave-segura',
    );
    await tester.enterText(
      find.byKey(const Key('auth-confirm-password')),
      'otra-clave',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    expect(repository.createAccountCalls, 0);
  });

  testWidgets('creates an account and opens the signed-in home screen', (
    tester,
  ) async {
    _setLargeTestView(tester);
    final repository = _TestAuthRepository();
    addTearDown(repository.close);
    await tester.pumpWidget(_appWith(repository));

    await tester.tap(find.text('¿No tienes cuenta? Regístrate'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'ana@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password')),
      'clave-segura',
    );
    await tester.enterText(
      find.byKey(const Key('auth-confirm-password')),
      'clave-segura',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(repository.createAccountCalls, 1);
    expect(find.text('Empieza por un objetivo'), findsOneWidget);
  });

  testWidgets('shows an error when credentials are rejected', (tester) async {
    _setLargeTestView(tester);
    final repository = _TestAuthRepository()
      ..signInError = FirebaseAuthException(code: 'invalid-credential');
    addTearDown(repository.close);
    await tester.pumpWidget(_appWith(repository));

    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'ana@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('auth-password')),
      'clave-segura',
    );
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();

    expect(find.text('Correo o contraseña incorrectos.'), findsOneWidget);
  });

  testWidgets('starts a Google sign-in flow', (tester) async {
    _setLargeTestView(tester);
    final repository = _TestAuthRepository();
    addTearDown(repository.close);
    await tester.pumpWidget(_appWith(repository));

    await tester.tap(find.byKey(const Key('auth-google')));
    await tester.pumpAndSettle();

    expect(repository.googleSignInCalls, 1);
    expect(find.text('Empieza por un objetivo'), findsOneWidget);
  });

  testWidgets('sends a password reset email', (tester) async {
    _setLargeTestView(tester);
    final repository = _TestAuthRepository();
    addTearDown(repository.close);
    await tester.pumpWidget(_appWith(repository));

    await tester.enterText(
      find.byKey(const Key('auth-email')),
      'ana@example.com',
    );
    await tester.tap(find.text('¿Olvidaste tu contraseña?'));
    await tester.pumpAndSettle();

    expect(repository.passwordResetEmails, ['ana@example.com']);
    expect(
      find.text('Revisa tu correo para restablecer la contraseña.'),
      findsOneWidget,
    );
  });
}

Widget _appWith(_TestAuthRepository repository) {
  return ProviderScope(
    overrides: [authRepositoryProvider.overrideWithValue(repository)],
    child: const RutinaFitnessApp(),
  );
}

void _setLargeTestView(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

class _TestAuthRepository implements AuthRepository {
  final _authState = StreamController<AppUser?>.broadcast(sync: true);
  AppUser? _currentUser;
  int signInCalls = 0;
  int createAccountCalls = 0;
  int googleSignInCalls = 0;
  Object? signInError;
  final List<String> passwordResetEmails = [];

  @override
  bool get isConfigured => true;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> get authStateChanges => _authState.stream;

  @override
  Future<AppUser> signInWithEmail(String email, String password) async {
    signInCalls++;
    if (signInError != null) throw signInError!;
    return _setSignedInUser(email);
  }

  @override
  Future<AppUser> createAccount(String email, String password) async {
    createAccountCalls++;
    return _setSignedInUser(email);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    passwordResetEmails.add(email);
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    googleSignInCalls++;
    return _setSignedInUser('google@example.com');
  }

  Future<void> close() => _authState.close();

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _authState.add(null);
  }

  AppUser _setSignedInUser(String email) {
    final user = AppUser(id: 'test-user', email: email);
    _currentUser = user;
    _authState.add(user);
    return user;
  }
}
