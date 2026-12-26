import 'dart:typed_data';

import 'package:image/image.dart' as img;

Uint8List squarePhoto(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw ArgumentError('Imagen no válida');
  final side = decoded.width < decoded.height ? decoded.width : decoded.height;
  final square = img.copyCrop(
    decoded,
    x: (decoded.width - side) ~/ 2,
    y: (decoded.height - side) ~/ 2,
    width: side,
    height: side,
  );
  final resized = img.copyResize(square, width: 800, height: 800);
  for (final quality in [85, 70, 55, 40]) {
    final data = Uint8List.fromList(img.encodeJpg(resized, quality: quality));
    if (data.length <= 1024 * 1024) return data;
  }
  throw StateError('La imagen supera 1 MB');
}
