import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ejemplos/main.dart';
import 'package:ejemplos/features/settings/presentation/settings_page.dart';

void main() {
  test('Textos de aplicación en UTF-8 sin caracteres dañados', () {
    final failures = <String>[];
    final brokenWord = RegExp(r'\p{L}\?\p{L}', unicode: true);
    final files = <File>[
      ...Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      File('android/app/src/main/AndroidManifest.xml'),
      File('ios/Runner/Info.plist'),
      File('web/index.html'),
    ];
    for (final file in files) {
      final text = utf8.decode(file.readAsBytesSync(), allowMalformed: false);
      final lines = const LineSplitter().convert(text);
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (brokenWord.hasMatch(line) ||
            line.contains('\uFFFD') ||
            RegExp(
              r'\u00C3[\u0080-\u00BF]|\u00C2[\u0080-\u00BF]|\u00E2(?:\u20AC|[\u0080-\u009F])',
            ).hasMatch(line)) {
          failures.add('${file.path}:${i + 1}');
        }
      }
    }
    expect(
      failures,
      isEmpty,
      reason: 'Revisar codificación de textos: ${failures.join(', ')}',
    );
  });
  testWidgets('El acceso conserva tildes y la ñ en las etiquetas', (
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
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    prefs.dispose();
  });
}
