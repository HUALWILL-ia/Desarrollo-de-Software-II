import 'package:flutter_test/flutter_test.dart';
import 'package:llankay/features/internships/domain/internship.dart';
import 'package:llankay/features/internships/data/internship_repository.dart';
import 'package:llankay/core/data/app_store.dart';
import 'package:llankay/features/auth/domain/auth_repository.dart';
import 'package:llankay/features/auth/presentation/providers.dart';

import '../flows_test.dart' show MemoryBox;

class ScopedStore extends AppStore {
  ScopedStore() : super(MemoryBox(), null, null);
  String user = 'student';
  @override
  String get uid => user;
}

void main() {
  const origin = Place(-13.5319, -71.9675, 'Zona de prueba');
  Internship offer(
    String id, {
    Place? place = origin,
    String mode = 'Presencial',
    String status = 'open',
  }) => Internship(
    id: id,
    ownerId: 'company',
    company: 'Empresa sintética',
    title: 'Prácticas Flutter',
    description: 'Oferta sintética de pruebas',
    mode: mode,
    status: status,
    email: 'company@example.invalid',
    url: '',
    updatedAt: 1,
    place: place,
  );
  test('HU11 distancia cero, simetría, antimeridiano y ciudades distintas', () {
    expect(origin.distanceKm(origin), closeTo(0, 0.000001));
    const lima = Place(-12.0464, -77.0428, 'Lima');
    expect(origin.distanceKm(lima), inInclusiveRange(550, 600));
    expect(origin.distanceKm(lima), closeTo(lima.distanceKm(origin), 0.000001));
    expect(
      const Place(0, 179.9, 'A').distanceKm(const Place(0, -179.9, 'B')),
      closeTo(22.239, 0.01),
    );
  });
  test('HU11 coordenadas y ofertas inválidas se rechazan', () {
    expect(const Place(91, 0, 'A').valid, false);
    expect(const Place(0, double.nan, 'A').valid, false);
    expect(const Place(0, 0, '').valid, false);
    expect(offer('a').validate(), isNull);
    expect(offer('a', place: null).validate(), isNotNull);
    expect(offer('r', mode: 'Remota', place: null).validate(), isNull);
    final data = offer('x').toJson();
    expect(Internship.fromJson('x', data).toJson(), data);
    expect(
      Internship.fromJson('x', {
        ...data,
        'url': 'http://example.org',
      }).validate(),
      isNotNull,
    );
    expect(
      Internship.fromJson('x', {...data, 'email': 'invalido'}).validate(),
      isNotNull,
    );
  });
  test('HU11 el mapa agrupa por dirección y omite las remotas', () {
    const zone = Place(-13.53, -71.96, 'Zona');
    const site = Place(-13.531, -71.96, 'Sede A');
    final groups = groupByPlace(
      nearbyInternships(
        [
          offer('a1', place: site),
          offer('a2', place: site, mode: 'Híbrida'),
          offer('b', place: const Place(-13.54, -71.96, 'Sede B')),
          offer('lejos', place: const Place(-12, -77, 'Lima')),
          offer('remota', place: site, mode: 'Remota'),
        ],
        zone,
        10,
      ),
    );
    expect(groups.map((g) => g.map((m) => m.offer.id).toList()).toList(), [
      ['a1', 'a2'],
      ['b'],
    ]);
  });
  test('HU11 filtra radio, excluye cerradas y ordena remotas al final', () {
    final values = [
      offer('far', place: const Place(-12, -77, 'Lejos')),
      offer('remote', mode: 'Remota', place: null),
      offer('near'),
      offer('closed', status: 'closed'),
    ];
    final result = nearbyInternships(values, origin, 10);
    expect(result.map((v) => v.offer.id), ['near', 'remote']);
    expect(result.first.km, 0);
    expect(result.last.km, isNull);
    expect(nearbyInternships(values, null, 10).single.offer.id, 'remote');
    expect(
      nearbyInternships(
        values,
        origin,
        10,
        includeRemote: false,
      ).single.offer.id,
      'near',
    );
    expect(() => nearbyInternships(values, origin, 0), throwsArgumentError);
  });
  test(
    'HU11 ubicación recordada se aísla por usuario y se puede borrar',
    () async {
      final store = ScopedStore();
      final scoped = InternshipRepository(null, store);
      expect(scoped.savedOrigin(), isNull);
      await scoped.rememberOrigin(origin);
      expect(scoped.savedOrigin()!.latitude, origin.latitude);
      store.user = 'another';
      expect(scoped.savedOrigin(), isNull);
      store.user = 'student';
      await scoped.rememberOrigin(null);
      expect(scoped.savedOrigin(), isNull);
      store.dispose();
    },
  );
  test('HU11 estudiante no puede abrir formularios de empresa', () {
    expect(
      redirectFor(
        const Session('s', UserRole.student),
        '/company/internship/new',
      ),
      '/student/profile',
    );
    expect(
      redirectFor(const Session('c', UserRole.company), '/company/location'),
      isNull,
    );
    expect(redirectFor(null, '/internships'), '/login');
  });
}
