import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:llankay/main.dart';
import 'package:llankay/core/router/app_router.dart';
import 'package:llankay/core/data/app_store.dart';
import 'package:llankay/features/auth/domain/auth_repository.dart';
import 'package:llankay/features/auth/presentation/providers.dart';
import 'package:llankay/features/settings/presentation/settings_page.dart';
import 'package:llankay/features/portfolio/presentation/providers.dart';
import 'package:llankay/features/internships/domain/internship.dart';
import 'package:llankay/features/internships/data/internship_repository.dart';
import 'package:llankay/features/internships/presentation/nearby_map.dart';

import 'flows_test.dart' show MemoryBox;

class TestStore extends AppStore {
  TestStore(this.user) : super(MemoryBox(), null, null);
  final String user;
  @override
  String get uid => user;
}

class TestOffers extends InternshipRepository {
  TestOffers(super.db, super.store);
  Internship? saved;
  List<Internship> offers = [];
  @override
  String newId() => 'new-offer';
  @override
  Future<Map<String, dynamic>?> company() async => {
    'name': 'Empresa sintética',
    'place': const Place(-13.53, -71.96, 'Sede de prueba').toJson(),
  };
  @override
  Future<OffersResult> list({String? ownerId}) async =>
      OffersResult(saved == null ? offers : [saved!]);
  @override
  Future<void> save(Internship offer) async {
    saved = offer;
  }
}

void main() {
  testWidgets('HU11 empresa publica oferta con ubicación heredada de su sede', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Preferences(await SharedPreferences.getInstance());
    final store = TestStore('company');
    final repo = TestOffers(null, store);
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        storeProvider.overrideWithValue(store),
        internshipsProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(
          (ref) => Stream.value(const Session('company', UserRole.company)),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LlankayApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/company/internship/new');
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Título de la práctica'),
      'Oferta de prueba',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Descripción, requisitos y horario'),
      'Descripción y requisitos de prueba',
    );
    await tester.scrollUntilVisible(
      find.widgetWithText(TextField, 'Correo de contacto'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Correo de contacto'),
      'company@example.invalid',
    );
    await tester.scrollUntilVisible(
      find.text('Publicar oferta'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publicar oferta'));
    await tester.pumpAndSettle();
    expect(repo.saved?.title, 'Oferta de prueba');
    expect(repo.saved?.place?.address, 'Sede de prueba');
    expect(repo.saved?.ownerId, 'company');
    expect(repo.saved?.validate(), isNull);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    store.dispose();
  });
  testWidgets('HU11 estudiante ve oferta cercana y no ve oferta lejana', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final prefs = Preferences(await SharedPreferences.getInstance());
    final store = TestStore('student');
    await store.cache(
      'internship-origin',
      const Place(-13.53, -71.96, 'Zona de prueba').toJson(),
    );
    final repo = TestOffers(null, store);
    Internship offer(String id, String title, Place place) => Internship(
      id: id,
      ownerId: 'company',
      company: 'Empresa sintética',
      title: title,
      description: 'Práctica de prueba',
      mode: 'Presencial',
      status: 'open',
      email: 'company@example.invalid',
      url: '',
      updatedAt: 1,
      place: place,
    );
    repo.offers = [
      offer(
        'near',
        'Oferta cercana',
        const Place(-13.5301, -71.96, 'Sede cercana'),
      ),
      offer(
        'mid',
        'Oferta a 20 km',
        const Place(-13.71, -71.96, 'Sede intermedia'),
      ),
      offer('far', 'Oferta lejana', const Place(-12, -77, 'Sede lejana')),
    ];
    final container = ProviderContainer(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        storeProvider.overrideWithValue(store),
        internshipsProvider.overrideWithValue(repo),
        sessionProvider.overrideWith(
          (ref) => Stream.value(const Session('student', UserRole.student)),
        ),
        mapTilesEnabledProvider.overrideWithValue(false),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const LlankayApp(),
      ),
    );
    await tester.pumpAndSettle();
    container.read(routerProvider).go('/internships');
    await tester.pumpAndSettle();
    expect(find.text('Oferta cercana'), findsOneWidget);
    expect(find.text('Oferta lejana'), findsNothing);
    expect(find.textContaining('Aprox.'), findsOneWidget);

    const near = ValueKey('map-pin-near'), mid = ValueKey('map-pin-mid');
    const far = ValueKey('map-pin-far');
    expect(find.byKey(near), findsOneWidget);
    expect(find.byKey(mid), findsNothing);
    expect(find.byKey(far), findsNothing);
    expect(find.text('1 práctica a menos de 10 km de tu zona'), findsOneWidget);

    await tester.ensureVisible(find.byKey(near));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(near));
    await tester.pumpAndSettle();
    expect(find.textContaining('en línea recta\nSede cercana'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('10 km'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10 km'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('25 km').last);
    await tester.pumpAndSettle();
    expect(find.byKey(near), findsOneWidget);
    expect(find.byKey(mid), findsOneWidget);
    expect(find.byKey(far), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    container.dispose();
    store.dispose();
  });
}
