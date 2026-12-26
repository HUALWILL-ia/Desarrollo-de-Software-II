import 'package:geolocator/geolocator.dart';

import '../domain/internship.dart';

class LocationService {
  Future<Place> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError(
        'Activa la ubicación del dispositivo o selecciona un punto en el mapa.',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError(
        'No se concedió ubicación. Puedes elegir un punto en el mapa sin dar permiso.',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return Place(
      position.latitude,
      position.longitude,
      'Ubicación del dispositivo',
    );
  }
}
