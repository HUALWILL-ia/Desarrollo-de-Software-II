import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';

/// Pantalla a la que el router envía a toda sesión con el correo sin verificar.
///
/// Comprueba sola cada pocos segundos si el usuario ya abrió el enlace, para
/// que no tenga que volver a iniciar sesión. Las reglas de Firestore exigen
/// `email_verified`, así que saltarse esta pantalla no da acceso a los datos.
class VerifyEmailPage extends ConsumerStatefulWidget {
  const VerifyEmailPage({super.key});

  /// Espera mínima entre reenvíos, para no agotar la cuota de correos.
  static const resendCooldown = 60;

  @override
  ConsumerState<VerifyEmailPage> createState() => _VerifyEmailPageState();
}

class _VerifyEmailPageState extends ConsumerState<VerifyEmailPage> {
  Timer? _poll, _tick;
  bool _busy = false;
  int _wait = VerifyEmailPage.resendCooldown;
  String? _message;

  @override
  void initState() {
    super.initState();
    _startCooldown();
    _poll = Timer.periodic(
      const Duration(seconds: 6),
      (_) => _check(silent: true),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    _tick?.cancel();
    super.dispose();
  }

  /// El registro acaba de enviar un correo: el botón de reenviar empieza
  /// bloqueado y se habilita al terminar la cuenta regresiva.
  void _startCooldown() {
    _tick?.cancel();
    _wait = VerifyEmailPage.resendCooldown;
    _tick = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _wait <= 1) {
        timer.cancel();
      }
      if (mounted) setState(() => _wait--);
    });
  }

  Future<void> _check({bool silent = false}) async {
    final auth = ref.read(authProvider);
    if (auth == null || (_busy && silent)) return;
    if (!silent) setState(() => _busy = true);
    try {
      final ok = await auth.checkVerification();
      if (!ok && !silent && mounted) {
        setState(
          () => _message =
              'Todavía no aparece verificado. Abre el enlace del correo y '
              'vuelve a intentarlo.',
        );
      }
    } catch (_) {
      if (!silent && mounted) {
        setState(() => _message = 'Necesitas conexión para esta acción');
      }
    } finally {
      if (!silent && mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final auth = ref.read(authProvider);
    if (auth == null) return;
    setState(() => _busy = true);
    String message;
    try {
      await auth.sendVerification();
      message = 'Te enviamos un nuevo enlace.';
      if (mounted) _startCooldown();
    } on FirebaseAuthException catch (e) {
      message = e.code == 'too-many-requests'
          ? 'Demasiados intentos. Espera unos minutos antes de reenviar.'
          : 'No se pudo enviar el correo. Revisa tu conexión.';
    } catch (_) {
      message = 'No se pudo enviar el correo. Revisa tu conexión.';
    }
    if (mounted) {
      setState(() {
        _busy = false;
        _message = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = ref.watch(sessionProvider).asData?.value?.email ?? '';
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(28),
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: scheme.primaryContainer,
                  child: Icon(
                    Icons.mark_email_unread_outlined,
                    size: 36,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Verifica tu correo',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                Text.rich(
                  TextSpan(
                    children: [
                      const TextSpan(text: 'Enviamos un enlace a '),
                      TextSpan(
                        text: email,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const TextSpan(
                        text:
                            '. Ábrelo para activar tu cuenta; esta pantalla '
                            'continuará sola.',
                      ),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Si no lo ves, revisa Spam o Correo no deseado. En correos '
                  'institucionales puede tardar unos minutos.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: _busy ? null : _check,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.verified_outlined),
                  label: const Text('Ya verifiqué'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _busy || _wait > 0 ? null : _resend,
                  icon: const Icon(Icons.refresh),
                  label: Text(
                    _wait > 0
                        ? 'Reenviar correo ($_wait s)'
                        : 'Reenviar correo',
                  ),
                ),
                if (_message != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _message!,
                    textAlign: TextAlign.center,
                    semanticsLabel: _message,
                  ),
                ],
                const SizedBox(height: 24),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => ref.read(authProvider)?.signOut(),
                  child: const Text('Usar otra cuenta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
