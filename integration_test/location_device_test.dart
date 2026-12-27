import 'dart:io';

import 'package:ejemplos/core/network/development_trust.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ejemplos/features/internships/data/location_service.dart';
import 'package:ejemplos/features/internships/data/place_search_service.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    const path = String.fromEnvironment('DEV_CA_FILE');
    if (path.isNotEmpty) {
      for (var i = 0; i < 100 && !await File(path).exists(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
    await configureDevelopmentTrust();
  });
  testWidgets('GPS Android recibe el punto de prueba del emulador', (
    tester,
  ) async {
    final point = await LocationService().current();
    expect(point.latitude, closeTo(-13.5319, 0.01));
    expect(point.longitude, closeTo(-71.9675, 0.01));
  });
  testWidgets('Photon responde a una búsqueda explícita de Cusco', (
    tester,
  ) async {
    final api = PlaceSearchService();
    try {
      final values = await api.search('Cusco Peru');
      expect(values, isNotEmpty);
      expect(values.any((p) => p.valid), true);
    } finally {
      api.close();
    }
  });
}
