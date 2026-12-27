import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../features/portfolio/domain/photo.dart';

/// Avatar circular: foto guardada en el perfil (data URI), URL antigua de
/// Storage o, si no hay foto, las iniciales del nombre (criterio de HU04).
class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.name,
    this.url = '',
    this.size = 96,
  });
  final String name, url;
  final double size;

  /// Decodificar base64 en cada reconstrucción sería costoso en el catálogo;
  /// se guardan los últimos avatares decodificados.
  static final _decoded = <String, Uint8List?>{};
  static Uint8List? _bytes(String value) {
    final key = value.length > 64
        ? '${value.length}:${value.substring(value.length - 64)}'
        : value;
    if (_decoded.containsKey(key)) return _decoded[key];
    if (_decoded.length >= 60) _decoded.remove(_decoded.keys.first);
    return _decoded[key] = avatarBytes(value);
  }

  @override
  Widget build(BuildContext context) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    final initials = parts.isEmpty
        ? '?'
        : '${parts.first.characters.first}${parts.length > 1 ? parts.last.characters.first : ''}'
              .toUpperCase();
    final fallback = Center(
      child: Text(
        initials,
        style: TextStyle(
          fontSize: size / 3,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onPrimaryContainer,
        ),
      ),
    );
    return Semantics(
      label: 'Foto de $name',
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.primaryContainer,
          border: Border.all(
            color: Theme.of(context).colorScheme.surface,
            width: 3,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: switch (url) {
          '' => fallback,
          _ when url.startsWith(avatarPrefix) => switch (_bytes(url)) {
            final Uint8List bytes => Image.memory(
              bytes,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              cacheWidth: (size * 2).round(),
              errorBuilder: (_, _, _) => fallback,
            ),
            null => fallback,
          },
          _ => Image.network(
            url,
            fit: BoxFit.cover,
            cacheWidth: (size * 2).round(),
            errorBuilder: (_, _, _) => fallback,
          ),
        },
      ),
    );
  }
}
