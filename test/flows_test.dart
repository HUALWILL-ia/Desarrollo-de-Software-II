import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:llankay/main.dart';
import 'package:llankay/core/data/app_store.dart';
import 'package:llankay/features/auth/domain/auth_repository.dart';
import 'package:llankay/features/auth/presentation/providers.dart';
import 'package:llankay/features/portfolio/presentation/providers.dart';
import 'package:llankay/features/settings/presentation/settings_page.dart';

class MemoryBox implements Box<dynamic> {
  final memory = <dynamic, dynamic>{};
  @override
  dynamic get(dynamic key, {dynamic defaultValue}) =>
      memory[key] ?? defaultValue;
  @override
  Future<void> put(dynamic key, dynamic value) async {
    memory[key] = value;
  }

  @override
  Future<void> delete(dynamic key) async {
    memory.remove(key);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FlowStore extends AppStore {
  FlowStore() : super(MemoryBox(), null, null);
  @override
  String get uid => 'synthetic-student';
}

void main() {
  testWidgets(
    'HU02/HU03 flujo de estudiante crea perfil privado y proyecto offline',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = Preferences(await SharedPreferences.getInstance());
      final store = FlowStore();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesProvider.overrideWithValue(prefs),
            storeProvider.overrideWithValue(store),
            sessionProvider.overrideWith(
              (ref) => Stream.value(
                const Session('synthetic-student', UserRole.student),
              ),
            ),
          ],
          child: const LlankayApp(),
        ),
      );
      await tester.pumpAndSettle();
      // Al iniciar sesión el estudiante llega a su portafolio; si aún no
      // existe, la pantalla ofrece crearlo.
      expect(find.text('Aún no hay un portafolio'), findsOneWidget);
      await tester.tap(find.text('Crear portafolio'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Estudiante Sintético');
      await tester.enterText(fields.at(1), 'Desarrollador');
      await tester.enterText(fields.at(2), 'Resumen profesional sintético');
      await tester.enterText(fields.at(3), 'Flutter, Dart');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Estudiante Sintético'), findsOneWidget);
      expect((await store.get('profiles', store.uid))!['shareEmail'], false);
      expect(store.pending, 2);
      await tester.scrollUntilVisible(
        find.text('Añadir'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Añadir'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Título del proyecto'),
        'Proyecto sintético',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Descripción'),
        'Descripción del proyecto de prueba',
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Personal').last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.widgetWithText(TextField, 'Tecnologías separadas por comas'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Tecnologías separadas por comas'),
        'Dart',
      );
      await tester.scrollUntilVisible(
        find.text('Publicar proyecto'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.drag(find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Publicar proyecto'));
      await tester.pumpAndSettle();
      expect(await store.projects(store.uid), hasLength(1));
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );
}
