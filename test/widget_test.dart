import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:llankay/main.dart';
import 'package:llankay/features/auth/domain/auth_repository.dart';
import 'package:llankay/features/auth/presentation/providers.dart';
import 'package:llankay/features/settings/presentation/settings_page.dart';

void main() {
  test('HU01 validaciones y protección de rutas', () {
    expect(AuthValidation.email('a@unsaac.edu.pe'), isNull);
    expect(AuthValidation.email('a b@unsaac.edu.pe'), isNotNull);
    expect(AuthValidation.password('Clave123'), isNull);
    for (final value in ['', 'clave123', 'Clav123', 'Claveabc']) {
      expect(AuthValidation.password(value), isNotNull);
    }
    expect(redirectFor(null, '/admin'), '/login');
    expect(
      redirectFor(const Session('a', UserRole.student), '/admin'),
      '/student/profile',
    );
    expect(
      redirectFor(
        const Session('b', UserRole.company),
        '/student/profile/edit',
      ),
      '/search',
    );
  });
  testWidgets('HU01 registro muestra solo roles públicos y valida datos', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Preferences(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ProviderScope(
        overrides: [preferencesProvider.overrideWithValue(prefs)],
        child: const LlankayApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bienvenido de nuevo'), findsOneWidget);
    final link = find.text('¿Aún no tienes cuenta? Crear cuenta');
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('Estudiante'), findsOneWidget);
    expect(find.text('Empresa'), findsOneWidget);
    expect(find.text('Administrador'), findsNothing);
    final submit = find.widgetWithText(FilledButton, 'Crear cuenta');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Selecciona un rol'), findsOneWidget);
    expect(find.text('Correo no válido'), findsOneWidget);
    // Fase 6: confirmación de contraseña obligatoria.
    expect(find.text('Repite tu contraseña'), findsOneWidget);
  });
}
