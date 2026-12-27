import 'package:flutter/foundation.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/internship.dart';

/// Explicit searches only. Public demo endpoint is for occasional MVP use.
class PlaceSearchService {
  PlaceSearchService({http.Client? client, Uri? endpoint})
    : _client = client ?? http.Client(),
      endpoint =
          endpoint ??
          Uri.parse(
            const String.fromEnvironment(
              'PHOTON_BASE_URL',
              defaultValue: 'https://photon.komoot.io',
            ),
          );
  final http.Client _client;
  final Uri endpoint;
  final Map<String, List<Place>> _cache = {};
  bool _busy = false;
  DateTime? _lastQuery;
  Future<List<Place>> search(String query) async {
    final text = query.trim();
    if (text.length < 3) {
      throw ArgumentError(
        'Escribe al menos 3 caracteres: ciudad, distrito o dirección.',
      );
    }
    if (text.length > 200) {
      throw ArgumentError('La búsqueda es demasiado larga.');
    }
    final key = text.toLowerCase();
    if (_cache.containsKey(key)) return _cache[key]!;
    if (_busy) throw StateError('Espera a que termine la búsqueda actual.');
    if (endpoint.scheme != 'https' &&
        endpoint.host != 'localhost' &&
        endpoint.host != '127.0.0.1') {
      throw StateError('El servicio de búsqueda debe usar HTTPS.');
    }
    final now = DateTime.now();
    if (_lastQuery != null &&
        now.difference(_lastQuery!) < const Duration(seconds: 1)) {
      throw StateError('Espera un segundo antes de hacer otra b\u00fasqueda.');
    }
    _lastQuery = now;
    _busy = true;
    try {
      final uri = endpoint
          .resolve('/api/')
          .replace(
            queryParameters: {
              'q': text,
              'limit': '5',
              'lat': '-13.5319',
              'lon': '-71.9675',
            },
          );
      final response = await _client
          .get(
            uri,
            headers: {
              'Accept': 'application/json',
              if (!kIsWeb) 'User-Agent': 'Llankay-UNSAAC/1.0 (+https://github.com/HUALWILL-ia/Desarrollo-de-Software-II)',
            },
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 429) {
        throw StateError(
          'El servicio está ocupado. Espera un momento o marca el punto en el mapa.',
        );
      }
      if (response.statusCode != 200) {
        throw StateError(
          'El buscador no está disponible (HTTP ${response.statusCode}). Intenta después o marca un punto.',
        );
      }
      final decoded =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final places = <Place>[];
      for (final feature in (decoded['features'] as List? ?? [])) {
        try {
          final f = Map<String, dynamic>.from(feature as Map),
              geometry = Map<String, dynamic>.from(f['geometry'] as Map),
              p = Map<String, dynamic>.from(f['properties'] as Map);
          if (geometry['type'] != 'Point') continue;
          final coordinates = geometry['coordinates'] as List;
          final parts = <String>[];
          for (final key in [
            'name',
            'street',
            'housenumber',
            'district',
            'city',
            'state',
            'country',
          ]) {
            final v = p[key]?.toString().trim() ?? '';
            if (v.isNotEmpty && !parts.contains(v)) parts.add(v);
          }
          final label = parts.join(', ');
          if (label.isEmpty) continue;
          final place = Place(
            (coordinates[1] as num).toDouble(),
            (coordinates[0] as num).toDouble(),
            label.length > 200 ? label.substring(0, 200) : label,
          );
          if (place.valid) places.add(place);
        } catch (_) {
          continue;
        }
      }
      if (_cache.length >= 30) _cache.remove(_cache.keys.first);
      return _cache[key] = List.unmodifiable(places);
    } finally {
      _busy = false;
    }
  }

  void close() => _client.close();
}
