import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ejemplos/features/internships/data/location_service.dart';
import 'package:ejemplos/features/internships/data/place_search_service.dart';
import 'package:ejemplos/features/internships/domain/offer_search.dart';

class FakeGeo extends GeolocatorPlatform {
  bool enabled = true;
  LocationPermission permission = LocationPermission.whileInUse;
  int requested = 0;
  Position? last;
  bool timeout = false;
  LocationSettings? settings;
  @override
  Future<bool> isLocationServiceEnabled() async => enabled;
  @override
  Future<LocationPermission> checkPermission() async => permission;
  @override
  Future<LocationPermission> requestPermission() async {
    requested++;
    return permission;
  }

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    settings = locationSettings;
    if (timeout) throw TimeoutException('GPS');
    return position(DateTime(2026));
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => last;
}

Position position(DateTime time) => Position(
  longitude: -71.9675,
  latitude: -13.5319,
  timestamp: time,
  accuracy: 15,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);
void main() {
  test('GPS Android solicita alta precisión con proveedor GPS', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final geo = FakeGeo();
    final p = await LocationService(platform: geo).current();
    expect(p.valid, true);
    expect((geo.settings as AndroidSettings).forceLocationManager, true);
    expect(geo.settings!.accuracy, LocationAccuracy.high);
  });
  test(
    'GPS apagado y permisos bloqueados tienen errores accionables',
    () async {
      final geo = FakeGeo()..enabled = false;
      await expectLater(
        LocationService(platform: geo).current(),
        throwsA(
          isA<LocationFailure>().having(
            (e) => e.problem,
            'tipo',
            LocationProblem.disabled,
          ),
        ),
      );
      geo.enabled = true;
      geo.permission = LocationPermission.deniedForever;
      await expectLater(
        LocationService(platform: geo).current(),
        throwsA(
          isA<LocationFailure>().having(
            (e) => e.problem,
            'tipo',
            LocationProblem.deniedForever,
          ),
        ),
      );
      expect(geo.requested, 0);
    },
  );
  test('Timeout no inventa ubicación: solo permite caché reciente', () async {
    final now = DateTime(2026, 12, 26);
    final geo = FakeGeo()
      ..timeout = true
      ..last = position(now.subtract(const Duration(minutes: 5)));
    await expectLater(
      LocationService(platform: geo, now: () => now).current(),
      throwsA(isA<LocationFailure>()),
    );
    geo.last = position(now.subtract(const Duration(seconds: 30)));
    expect(
      (await LocationService(platform: geo, now: () => now).current()).valid,
      true,
    );
  });
  test(
    'Photon interpreta GeoJSON longitud/latitud y reutiliza caché',
    () async {
      var calls = 0;
      final service = PlaceSearchService(
        client: MockClient((request) async {
          calls++;
          expect(request.url.host, 'photon.komoot.io');
          expect(request.url.queryParameters['q'], 'Cusco');
          return http.Response(
            jsonEncode({
              'features': [
                {
                  'geometry': {
                    'type': 'Point',
                    'coordinates': [-71.9675, -13.5319],
                  },
                  'properties': {'name': 'Cusco', 'country': 'Perú'},
                },
                {
                  'geometry': {
                    'type': 'Point',
                    'coordinates': [999, 999],
                  },
                  'properties': {'name': 'Invalid'},
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      );
      addTearDown(service.close);
      final values = await service.search('Cusco');
      expect(values, hasLength(1));
      expect(values.first.latitude, -13.5319);
      expect(values.first.address, contains('Perú'));
      await service.search('Cusco');
      expect(calls, 1);
    },
  );
  test('Photon maneja límite, fallos y búsquedas vacías', () async {
    final service = PlaceSearchService(
      client: MockClient((_) async => http.Response('', 429)),
    );
    addTearDown(service.close);
    await expectLater(service.search('a'), throwsArgumentError);
    await expectLater(service.search('Cusco'), throwsStateError);
  });
  test('Buscar ofertas ignora acentos y combina palabras', () {
    expect(
      matchesOfferText(
        'practicas  flutter',
        'Equipo Cusco',
        'Prácticas de desarrollo',
        'Flutter y Dart',
      ),
      true,
    );
    expect(
      matchesOfferText('flutter python', 'Equipo', 'Flutter', 'Dart'),
      false,
    );
  });
}
