import '../../../core/config/backend.dart';
import '../../../core/widgets/app_text.dart';
import '../../../core/widgets/llankay_logo.dart';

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
      confirm = TextEditingController(),
      name = TextEditingController();
  UserRole? role;
  bool busy = false, showPassword = false, showConfirm = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirm.dispose();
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
      setState(() => error = Backend.problem);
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
      if (mounted) setState(() => error = AuthValidation.authError(e.code));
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
                      LlankayLogo(size: 52),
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
                    obscureText: !showPassword,
                    textInputAction: widget.register
                        ? TextInputAction.next
                        : TextInputAction.done,
                    onChanged: widget.register ? (_) => setState(() {}) : null,
                    decoration: InputDecoration(
                      labelText: 'Contraseña',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: showPassword
                            ? 'Ocultar contraseña'
                            : 'Mostrar contraseña',
                        onPressed: () =>
                            setState(() => showPassword = !showPassword),
                        icon: Icon(
                          showPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                      ),
                    ),
                    validator: widget.register
                        ? AuthValidation.password
                        : (v) => v == null || v.isEmpty
                              ? 'Ingresa tu contraseña'
                              : null,
                  ),
                  if (widget.register) ...[
                    const SizedBox(height: 8),
                    // Requisitos en vivo: se marcan mientras se escribe.
                    for (final (label, ok)
                        in AuthValidation.passwordChecks(password.text))
                      Padding(
                        padding: const EdgeInsets.only(left: 12, top: 2),
                        child: Row(
                          children: [
                            Icon(
                              ok
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 16,
                              color: ok
                                  ? Colors.green.shade700
                                  : Theme.of(context).colorScheme.outline,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              label,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: confirm,
                      obscureText: !showConfirm,
                      decoration: InputDecoration(
                        labelText: 'Confirmar contraseña',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        suffixIcon: IconButton(
                          tooltip: showConfirm
                              ? 'Ocultar contraseña'
                              : 'Mostrar contraseña',
                          onPressed: () =>
                              setState(() => showConfirm = !showConfirm),
                          icon: Icon(
                            showConfirm
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (v) =>
                          AuthValidation.confirmation(v, password.text),
                    ),
                  ],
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
                    Text(Backend.problem ?? '', textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
