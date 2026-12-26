import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ejemplos/main.dart';
import 'package:ejemplos/features/auth/domain/auth_repository.dart';

void main() {
  test('HU01 valida correo y contraseña', () {
    expect(AuthValidation.email('a@unsaac.edu.pe'), isNull);
    for (final email in ['', 'a@', 'a b@unsaac.edu.pe']) {
      expect(AuthValidation.email(email), isNotNull);
    }
    expect(AuthValidation.password('Clave123'), isNull);
    for (final password in ['', 'clave123', 'Clav123', 'Claveabc']) {
      expect(AuthValidation.password(password), isNotNull);
    }
  });
  testWidgets('inicio identifica el estado real sin backend', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LlankayApp()));
    await tester.pumpAndSettle();
    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    expect(find.text('Fundamentos en desarrollo'), findsOneWidget);
    await tester.tap(find.text('Acerca de Llank’ay'));
    await tester.pumpAndSettle();
    expect(find.text('0.1.0 • Fundamentos'), findsOneWidget);
  });
}
