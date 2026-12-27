import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Recorte cuadrado centrado, a 800 px y como máximo 1 MB (criterio de HU04).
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

/// Lado del avatar que se guarda en Firestore.
const avatarSide = 256;

/// Tamaño máximo del JPEG del avatar. En base64 ocupa un tercio más
/// (unos 54 KB), muy por debajo del límite de 1 MiB de un documento.
const avatarMaxBytes = 40 * 1024;

/// Prefijo de los avatares guardados dentro del perfil.
const avatarPrefix = 'data:image/jpeg;base64,';

/// Sin Cloud Storage (plan Spark), la foto se guarda dentro del documento
/// `profiles/{uid}`. Se reduce a 256 × 256 y se baja la calidad hasta que
/// pese 40 KB o menos, para que el catálogo de 20 perfiles siga siendo liviano.
Uint8List avatarPhoto(Uint8List squareJpeg) {
  final decoded = img.decodeImage(squareJpeg);
  if (decoded == null) throw ArgumentError('Imagen no válida');
  final small = img.copyResize(
    decoded,
    width: avatarSide,
    height: avatarSide,
    interpolation: img.Interpolation.average,
  );
  for (final quality in [80, 70, 60, 50, 40, 30]) {
    final data = Uint8List.fromList(img.encodeJpg(small, quality: quality));
    if (data.length <= avatarMaxBytes) return data;
  }
  throw StateError('No se pudo reducir la foto a 40 KB');
}

/// `data:image/jpeg;base64,...` listo para guardar en el campo `photo`.
String avatarDataUri(Uint8List jpeg) => '$avatarPrefix${base64Encode(jpeg)}';

/// Bytes de un avatar guardado como data URI; `null` si es una URL u otro valor.
Uint8List? avatarBytes(String value) {
  if (!value.startsWith(avatarPrefix)) return null;
  final data = value.substring(avatarPrefix.length);
  // base64Decode también acepta el alfabeto «URL» (- y _); las reglas solo
  // admiten el estándar, así que se valida igual aquí.
  if (!_base64.hasMatch(data)) return null;
  try {
    return base64Decode(data);
  } on FormatException {
    return null;
  }
}

final _base64 = RegExp(r'^[A-Za-z0-9+/]+={0,2}$');
