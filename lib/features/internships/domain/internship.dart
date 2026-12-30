import 'dart:math' as math;

import '../../auth/domain/auth_repository.dart';

class Place {
  const Place(this.latitude, this.longitude, this.address);
  final double latitude, longitude;
  final String address;
  bool get valid =>
      latitude.isFinite &&
      longitude.isFinite &&
      latitude >= -90 &&
      latitude <= 90 &&
      longitude >= -180 &&
      longitude <= 180 &&
      address.trim().isNotEmpty &&
      address.length <= 200;
  Map<String, dynamic> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'address': address.trim(),
  };
  factory Place.fromJson(Map<String, dynamic> data) => Place(
    (data['latitude'] as num).toDouble(),
    (data['longitude'] as num).toDouble(),
    data['address'] as String,
  );
  double distanceKm(Place other) {
    final a = latitude * math.pi / 180, b = other.latitude * math.pi / 180;
    final dl = (other.latitude - latitude) * math.pi / 180,
        ds = (other.longitude - longitude) * math.pi / 180;
    final h =
        math.pow(math.sin(dl / 2), 2) +
        math.cos(a) * math.cos(b) * math.pow(math.sin(ds / 2), 2);
    return 6371 * 2 * math.asin(math.sqrt(h.clamp(0, 1)));
  }
}

class Internship {
  const Internship({
    required this.id,
    required this.ownerId,
    required this.company,
    required this.title,
    required this.description,
    required this.mode,
    required this.status,
    required this.email,
    required this.url,
    required this.updatedAt,
    this.place,
  });
  final String id,
      ownerId,
      company,
      title,
      description,
      mode,
      status,
      email,
      url;
  final Place? place;
  final int updatedAt;
  static const modes = ['Presencial', 'Híbrida', 'Remota'];
  String? validate() {
    if (company.trim().isEmpty || company.length > 100) {
      return 'Ingresa el nombre de la empresa (máx. 100 caracteres).';
    }
    if (title.trim().isEmpty || title.length > 100) {
      return 'Ingresa un título de hasta 100 caracteres.';
    }
    if (description.trim().isEmpty || description.length > 1500) {
      return 'Describe la práctica (máx. 1500 caracteres).';
    }
    if (!modes.contains(mode) || !['open', 'closed'].contains(status)) {
      return 'Selecciona una modalidad válida.';
    }
    if (mode != 'Remota' && (place == null || !place!.valid)) {
      return 'Selecciona la ubicación de la práctica e ingresa su dirección.';
    }
    if (place != null && !place!.valid) return 'Ubicación no válida.';
    if ((email.isNotEmpty && AuthValidation.email(email) != null) ||
        email.length > 200) {
      return 'Correo de contacto no válido.';
    }
    final uri = Uri.tryParse(url);
    if (url.isNotEmpty &&
        (uri == null ||
            uri.scheme != 'https' ||
            uri.host.isEmpty ||
            url.length > 500)) {
      return 'Usa un enlace de contacto HTTPS válido.';
    }
    if (email.isEmpty && url.isEmpty) {
      return 'Ingresa un correo de contacto o un enlace HTTPS.';
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'ownerId': ownerId,
    'company': company.trim(),
    'title': title.trim(),
    'description': description.trim(),
    'mode': mode,
    'status': status,
    'email': email.trim(),
    'url': url.trim(),
    'place': place?.toJson(),
    'updatedAt': updatedAt,
  };
  factory Internship.fromJson(String id, Map<String, dynamic> data) =>
      Internship(
        id: id,
        ownerId: data['ownerId'] as String,
        company: data['company'] as String,
        title: data['title'] as String,
        description: data['description'] as String,
        mode: data['mode'] as String,
        status: data['status'] as String,
        email: data['email'] as String,
        url: data['url'] as String,
        updatedAt: data['updatedAt'] as int,
        place: data['place'] == null
            ? null
            : Place.fromJson(Map<String, dynamic>.from(data['place'] as Map)),
      );
}

class NearbyInternship {
  const NearbyInternship(this.offer, this.km);
  final Internship offer;
  final double? km;
}

/// Agrupa por dirección las prácticas que se pueden dibujar en el mapa: las que
/// tienen distancia. Las remotas se omiten. Cada grupo es un marcador.
List<List<NearbyInternship>> groupByPlace(Iterable<NearbyInternship> matches) {
  final groups = <String, List<NearbyInternship>>{};
  for (final match in matches) {
    final place = match.offer.place;
    if (match.km == null || place == null) continue;
    final key =
        '${place.latitude.toStringAsFixed(5)},${place.longitude.toStringAsFixed(5)}';
    groups.putIfAbsent(key, () => []).add(match);
  }
  return groups.values.toList();
}

List<NearbyInternship> nearbyInternships(
  Iterable<Internship> offers,
  Place? origin,
  double radius, {
  bool includeRemote = true,
}) {
  if (!radius.isFinite || radius <= 0 || radius > 100) {
    throw ArgumentError('Radio entre 1 y 100 km');
  }
  if (origin != null && !origin.valid) throw ArgumentError('Invalid origin');
  final result = <NearbyInternship>[];
  for (final offer in offers) {
    if (offer.status != 'open') continue;
    if (offer.mode == 'Remota') {
      if (includeRemote) result.add(NearbyInternship(offer, null));
      continue;
    }
    if (origin == null || offer.place == null) continue;
    final distance = origin.distanceKm(offer.place!);
    if (distance <= radius) result.add(NearbyInternship(offer, distance));
  }
  result.sort((a, b) {
    if (a.km == null && b.km == null) {
      return b.offer.updatedAt.compareTo(a.offer.updatedAt);
    }
    if (a.km == null) return 1;
    if (b.km == null) return -1;
    final compared = a.km!.compareTo(b.km!);
    return compared != 0 ? compared : a.offer.id.compareTo(b.offer.id);
  });
  return result;
}
