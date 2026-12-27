import '../../../core/widgets/app_text.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/auth_repository.dart';
import 'providers.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({super.key, this.register = false});
  final bool register;
  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final form = GlobalKey<FormState>();
  final email = TextEditingController(),
      password = TextEditingController(),
      name = TextEditingController();
  UserRole? role;
  bool busy = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    name.dispose();
    super.dispose();
  }

  Future<void> submit({bool reset = false}) async {
    if (reset
        ? AuthValidation.email(email.text) != null
        : !form.currentState!.validate()) {
      if (reset) setState(() => error = 'Correo no válido');
      return;
    }
    final auth = ref.read(authProvider);
    if (auth == null) {
      setState(() => error = 'Firebase no configurado. No se enviaron datos.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (reset) {
        await auth.resetPassword(email.text);
        if (mounted) {
          setState(
            () => error = 'Revisa tu correo para restablecer tu contraseña.',
          );
        }
      } else if (widget.register) {
        await auth.register(name.text, email.text, password.text, role!);
      } else {
        await auth.signIn(email.text, password.text);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(
          () => error = switch (e.code) {
            'email-already-in-use' => 'Este correo ya tiene una cuenta',
            'network-request-failed' => 'Necesitas conexión para esta acción',
            'too-many-requests' => 'Demasiados intentos. Intenta más tarde.',
            _ => 'No se pudo completar la operación. Comprueba tus datos.',
          },
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              error = 'No se pudo completar la operación. Intenta nuevamente.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Row(
                    children: [
                      CircleAvatar(child: AppText('LL')),
                      SizedBox(width: 12),
                      Text(
                        'Llank’ay',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 36),
                  Text(
                    widget.register ? 'PASO 1 DE 2' : 'TU TALENTO, VISIBLE',
                    style: const TextStyle(letterSpacing: 2, fontSize: 11),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.register ? 'Crea tu cuenta' : 'Bienvenido de nuevo',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Conecta tu trabajo académico con nuevas oportunidades.',
                  ),
                  const SizedBox(height: 24),
                  if (widget.register) ...[
                    FormField<UserRole>(
                      validator: (_) =>
                          role == null ? 'Selecciona un rol' : null,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SegmentedButton<UserRole>(
                            emptySelectionAllowed: true,
                            segments: const [
                              ButtonSegment(
                                value: UserRole.student,
                                label: AppText('Estudiante'),
                              ),
                              ButtonSegment(
                                value: UserRole.company,
                                label: AppText('Empresa'),
                              ),
                            ],
                            selected: role == null ? {} : {role!},
                            onSelectionChanged: busy
                                ? null
                                : (values) {
                                    setState(() => role = values.firstOrNull);
                                    field.didChange(role);
                                  },
                          ),
                          if (field.errorText != null)
                            Text(
                              field.errorText!,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: name,
                      decoration: const InputDecoration(
                        labelText: 'Nombre completo',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Ingresa tu nombre'
                          : null,
                    ),
                    const SizedBox(height: 20),
                  ],
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo electrónico',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    validator: AuthValidation.email,
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: password,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      helperText: widget.register
                          ? '8 caracteres, una mayúscula y un número'
                          : null,
                    ),
                    validator: widget.register
                        ? AuthValidation.password
                        : (v) => v == null || v.isEmpty
                              ? 'Ingresa tu contraseña'
                              : null,
                  ),
                  if (!widget.register)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: busy ? null : () => submit(reset: true),
                        child: const AppText('¿Olvidaste tu contraseña?'),
                      ),
                    ),
                  const SizedBox(height: 20),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: AppText(error!, semanticsLabel: error),
                    ),
                  FilledButton(
                    onPressed: busy ? null : submit,
                    child: busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            widget.register ? 'Crear cuenta' : 'Iniciar sesión',
                          ),
                  ),
                  TextButton(
                    onPressed: busy
                        ? null
                        : () => context.go(
                            widget.register ? '/login' : '/register',
                          ),
                    child: AppText(
                      widget.register
                          ? 'Ya tengo una cuenta'
                          : '¿Aún no tienes cuenta? Crear cuenta',
                    ),
                  ),
                  if (ref.watch(authProvider) == null)
                    const Text(
                      'Entorno sin Firebase configurado',
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
