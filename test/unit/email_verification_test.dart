import 'package:llankay/features/auth/domain/auth_repository.dart';
import 'package:llankay/features/auth/presentation/providers.dart';
import 'package:llankay/features/auth/presentation/verify_email_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuth implements AuthRepository {
  int checks = 0, sends = 0;
  bool verifiedOnServer = false;
  @override
  Future<bool> checkVerification() async {
    checks++;
    return verifiedOnServer;
  }

  @override
  Future<void> sendVerification() async => sends++;
  @override
  Stream<Session?> sessionChanges() => const Stream.empty();
  @override
  Future<void> signIn(String email, String password) async {}
  @override
  Future<void> register(String n, String e, String p, UserRole r) async {}
  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> signOut() async {}
}

void main() {
  const pending = Session(
    's',
    UserRole.student,
    verified: false,
    email: 'estudiante@unsaac.edu.pe',
  );

  group('Verificación de correo · router', () {
    test('sin verificar, cualquier ruta lleva a /verify', () {
      for (final path in ['/login', '/register', '/search', '/student/profile']) {
        expect(redirectFor(pending, path), '/verify', reason: path);
      }
      expect(redirectFor(pending, '/verify'), isNull);
    });

    test('ya verificado, /verify lleva al inicio de su rol', () {
      expect(
        redirectFor(const Session('s', UserRole.student), '/verify'),
        '/student/profile/edit',
      );
      expect(
        redirectFor(const Session('c', UserRole.company), '/verify'),
        '/search',
      );
    });

    test('al iniciar sesión, el estudiante entra a su portafolio', () {
      const student = Session('s', UserRole.student);
      expect(redirectFor(student, '/login'), '/student/profile');
      expect(redirectFor(student, '/register'), '/student/profile');
      expect(
        redirectFor(const Session('c', UserRole.company), '/login'),
        '/search',
      );
    });

    test('sin sesión, /verify lleva al login', () {
      expect(redirectFor(null, '/verify'), '/login');
    });
  });

  testWidgets('pantalla de verificación: correo, comprobación y reenvío', (
    tester,
  ) async {
    final auth = _FakeAuth();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWithValue(auth),
          sessionProvider.overrideWith((ref) => Stream.value(pending)),
        ],
        child: const MaterialApp(home: VerifyEmailPage()),
      ),
    );
    await tester.pump();
    expect(find.textContaining('estudiante@unsaac.edu.pe'), findsOneWidget);

    // Recién registrado: el reenvío espera la cuenta regresiva.
    final resend = find.widgetWithText(OutlinedButton, 'Reenviar correo (60 s)');
    expect(tester.widget<OutlinedButton>(resend).onPressed, isNull);

    await tester.tap(find.text('Ya verifiqué'));
    await tester.pump();
    expect(auth.checks, 1);
    expect(find.textContaining('Todavía no aparece verificado'), findsOneWidget);

    // Pasado el minuto se puede reenviar.
    await tester.pump(const Duration(seconds: 61));
    await tester.tap(find.text('Reenviar correo'));
    await tester.pump();
    expect(auth.sends, 1);
    expect(find.text('Te enviamos un nuevo enlace.'), findsOneWidget);

    // Desmontar cancela los temporizadores de la pantalla.
    await tester.pumpWidget(const SizedBox());
  });
}
