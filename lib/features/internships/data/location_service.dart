import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../domain/internship.dart';

enum LocationProblem { disabled, denied, deniedForever, timeout, unavailable }

class LocationFailure implements Exception {
  const LocationFailure(this.problem, this.message);
  final LocationProblem problem;
  final String message;
  @override
  String toString() => message;
}

class LocationService {
  LocationService({GeolocatorPlatform? platform, DateTime Function()? now})
    : _platform = platform ?? GeolocatorPlatform.instance,
      _now = now ?? DateTime.now;
  final GeolocatorPlatform _platform;
  final DateTime Function() _now;
  Future<Place> current() async {
    if (!await _platform.isLocationServiceEnabled()) {
      throw const LocationFailure(
        LocationProblem.disabled,
        'El GPS está desactivado. Actívalo o busca tu ciudad o dirección en el mapa.',
      );
    }
    var permission = await _platform.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await _platform.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationFailure(
        LocationProblem.deniedForever,
        'El permiso de ubicación está bloqueado. Puedes habilitarlo en Ajustes o buscar tu dirección.',
      );
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      throw const LocationFailure(
        LocationProblem.denied,
        'No se concedió ubicación. Puedes buscar una dirección o marcar un punto sin usar GPS.',
      );
    }
    try {
      final settings =
          !kIsWeb && defaultTargetPlatform == TargetPlatform.android
          ? AndroidSettings(
              accuracy: LocationAccuracy.high,
              forceLocationManager: true,
              timeLimit: const Duration(seconds: 25),
            )
          : const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 25),
            );
      final position = await _platform
          .getCurrentPosition(locationSettings: settings)
          .timeout(const Duration(seconds: 27));
      return _place(position);
    } on TimeoutException {
      final last = await _recent();
      if (last != null) return last;
      throw const LocationFailure(
        LocationProblem.timeout,
        'No llegó una señal GPS a tiempo. Comprueba la ubicación del dispositivo, intenta al aire libre o busca tu dirección en el mapa.',
      );
    } catch (e) {
      if (e is LocationFailure) rethrow;
      final last = await _recent();
      if (last != null) return last;
      throw const LocationFailure(
        LocationProblem.unavailable,
        'No fue posible obtener la ubicación. Intenta al aire libre o usa la búsqueda del mapa.',
      );
    }
  }

  Future<Place?> _recent() async {
    try {
      final p = await _platform.getLastKnownPosition().timeout(
        const Duration(seconds: 2),
      );
      if (p == null) return null;
      final age = _now().difference(p.timestamp);
      if (age.isNegative || age > const Duration(minutes: 2)) return null;
      return _place(p);
    } catch (_) {
      return null;
    }
  }

  Place _place(Position position) {
    final p = Place(
      position.latitude,
      position.longitude,
      'Ubicación GPS del dispositivo',
    );
    if (!p.valid) {
      throw const LocationFailure(
        LocationProblem.unavailable,
        'El dispositivo devolvió coordenadas no válidas.',
      );
    }
    return p;
  }
}
