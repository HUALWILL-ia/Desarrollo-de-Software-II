import 'dart:typed_data';

import 'package:ejemplos/core/widgets/profile_avatar.dart';
import 'package:ejemplos/features/portfolio/domain/photo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// Imagen con ruido: comprime mal, así se prueba el peor caso de tamaño.
Uint8List noisyJpeg(int width, int height) {
  final image = img.Image(width: width, height: height);
  var seed = 7;
  for (final pixel in image) {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    pixel
      ..r = seed & 255
      ..g = (seed >> 8) & 255
      ..b = (seed >> 16) & 255;
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 95));
}

void main() {
  group('HU04 · foto sin Storage', () {
    test('el avatar queda en 256 × 256 y pesa 40 KB o menos', () {
      final avatar = avatarPhoto(squarePhoto(noisyJpeg(1200, 900)));
      final decoded = img.decodeJpg(avatar)!;
      expect(decoded.width, avatarSide);
      expect(decoded.height, avatarSide);
      expect(avatar.length, lessThanOrEqualTo(avatarMaxBytes));
    });

    test('data URI: prefijo, ida y vuelta y límite de las reglas', () {
      final avatar = avatarPhoto(squarePhoto(noisyJpeg(600, 600)));
      final uri = avatarDataUri(avatar);
      expect(uri, startsWith('data:image/jpeg;base64,'));
      // firestore.rules: photoValid admite hasta 60 000 caracteres.
      expect(uri.length, lessThanOrEqualTo(60000));
      expect(avatarBytes(uri), avatar);
      expect(avatarBytes('https://example.invalid/foto.jpg'), isNull);
      expect(avatarBytes('${avatarPrefix}no-es-base64'), isNull);
    });
  });

  testWidgets('ProfileAvatar: foto guardada o iniciales', (tester) async {
    final uri = avatarDataUri(
      avatarPhoto(squarePhoto(noisyJpeg(300, 300))),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Row(
          children: [
            ProfileAvatar(name: 'Ana Quispe', url: uri),
            const ProfileAvatar(name: 'Luis Mamani'),
          ],
        ),
      ),
    );
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('LM'), findsOneWidget);
  });
}
