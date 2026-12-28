import 'package:llankay/features/auth/domain/auth_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Registro · contraseña', () {
    test('confirmación vacía, distinta e igual', () {
      expect(AuthValidation.confirmation('', 'Clave123'), 'Repite tu contraseña');
      expect(
        AuthValidation.confirmation('Clave124', 'Clave123'),
        'Las contraseñas no coinciden',
      );
      expect(AuthValidation.confirmation('Clave123', 'Clave123'), isNull);
    });

    test('requisitos en vivo', () {
      bool all(String s) => AuthValidation.passwordChecks(s).every((c) => c.$2);
      expect(all('clave'), isFalse);
      expect(AuthValidation.passwordChecks('clave12').map((c) => c.$2), [
        false,
        false,
        true,
      ]);
      expect(all('Clave123'), isTrue);
    });

    test('errores de Firebase en español', () {
      expect(
        AuthValidation.authError('invalid-credential'),
        'Correo o contraseña incorrectos',
      );
      expect(
        AuthValidation.authError('email-already-in-use'),
        'Este correo ya tiene una cuenta',
      );
      expect(AuthValidation.authError('otro'), contains('No se pudo'));
    });
  });
}
