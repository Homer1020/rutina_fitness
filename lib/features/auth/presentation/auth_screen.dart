import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth_providers.dart';
import '../data/unconfigured_auth_repository.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isRegistering = false;
  bool _isBusy = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final authRepository = ref.read(authRepositoryProvider);
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      if (_isRegistering) {
        await authRepository.createAccount(
          _emailController.text,
          _passwordController.text,
        );
      } else {
        await authRepository.signInWithEmail(
          _emailController.text,
          _passwordController.text,
        );
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = _errorFor(error));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    final authRepository = ref.read(authRepositoryProvider);
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await authRepository.signInWithGoogle();
    } catch (error) {
      if (mounted) setState(() => _errorMessage = _errorFor(error));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      setState(
        () => _errorMessage = 'Escribe un correo válido para continuar.',
      );
      return;
    }
    final authRepository = ref.read(authRepositoryProvider);
    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });
    try {
      await authRepository.sendPasswordResetEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Revisa tu correo para restablecer la contraseña.'),
          ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = _errorFor(error));
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authRepository = ref.watch(authRepositoryProvider);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                elevation: 0,
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.fitness_center_rounded,
                          size: 44,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Rutina Fitness',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _isRegistering
                              ? 'Crea tu cuenta y empieza a planificar.'
                              : 'Tu próximo entrenamiento empieza aquí.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const SizedBox(height: 24),
                        if (!authRepository.isConfigured) ...[
                          const _FirebaseSetupNotice(),
                          const SizedBox(height: 20),
                        ],
                        TextFormField(
                          key: const Key('auth-email'),
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                          validator: (value) =>
                              _isValidEmail(value?.trim() ?? '')
                              ? null
                              : 'Escribe un correo válido.',
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('auth-password'),
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          autofillHints: _isRegistering
                              ? const [AutofillHints.newPassword]
                              : const [AutofillHints.password],
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword
                                  ? 'Mostrar contraseña'
                                  : 'Ocultar contraseña',
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) {
                            if ((value ?? '').isEmpty) {
                              return 'Escribe tu contraseña.';
                            }
                            if (_isRegistering && (value ?? '').length < 8) {
                              return 'Usa al menos 8 caracteres.';
                            }
                            return null;
                          },
                        ),
                        if (_isRegistering) ...[
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const Key('auth-confirm-password'),
                            controller: _confirmPasswordController,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Confirmar contraseña',
                              prefixIcon: Icon(Icons.lock_outline),
                            ),
                            validator: (value) =>
                                value == _passwordController.text
                                ? null
                                : 'Las contraseñas no coinciden.',
                          ),
                        ],
                        if (!_isRegistering)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _isBusy ? null : _sendPasswordReset,
                              child: const Text('¿Olvidaste tu contraseña?'),
                            ),
                          ),
                        if (_errorMessage != null) ...[
                          const SizedBox(height: 8),
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              _errorMessage!,
                              key: const Key('auth-error'),
                              style: TextStyle(color: colorScheme.error),
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        FilledButton(
                          key: const Key('auth-submit'),
                          onPressed: _isBusy ? null : _submit,
                          child: _isBusy
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _isRegistering
                                      ? 'Crear cuenta'
                                      : 'Iniciar sesión',
                                ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          key: const Key('auth-google'),
                          onPressed: _isBusy ? null : _signInWithGoogle,
                          icon: const Icon(Icons.g_mobiledata, size: 28),
                          label: const Text('Continuar con Google'),
                        ),
                        const SizedBox(height: 16),
                        TextButton(
                          onPressed: _isBusy
                              ? null
                              : () => setState(() {
                                  _isRegistering = !_isRegistering;
                                  _errorMessage = null;
                                }),
                          child: Text(
                            _isRegistering
                                ? '¿Ya tienes cuenta? Inicia sesión'
                                : '¿No tienes cuenta? Regístrate',
                          ),
                        ),
                        TextButton(
                          onPressed: () => context.push('/exercises'),
                          child: const Text('Explorar ejercicios sin cuenta'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FirebaseSetupNotice extends StatelessWidget {
  const _FirebaseSetupNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('firebase-setup-notice'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        '${UnconfiguredAuthRepository.message} Los accesos no funcionarán hasta iniciar la app con la configuración del proyecto.',
      ),
    );
  }
}

bool _isValidEmail(String email) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email);

String _errorFor(Object error) {
  if (error is StateError) return error.message.toString();
  if (error is FirebaseAuthException) {
    return switch (error.code) {
      'email-already-in-use' => 'Ya existe una cuenta con ese correo.',
      'invalid-email' => 'El correo no tiene un formato válido.',
      'weak-password' => 'La contraseña es demasiado débil.',
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'Correo o contraseña incorrectos.',
      'network-request-failed' => 'No hay conexión. Inténtalo de nuevo.',
      'too-many-requests' => 'Demasiados intentos. Espera un momento.',
      'operation-not-allowed' =>
        'Este método de acceso no está habilitado en Firebase.',
      _ => 'No se pudo completar el acceso. Inténtalo de nuevo.',
    };
  }
  return 'No se pudo completar el acceso. Inténtalo de nuevo.';
}
