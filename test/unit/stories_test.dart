import 'dart:io';

import 'package:ejemplos/core/data/sync_policy.dart';

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:ejemplos/core/data/app_store.dart';
import 'package:ejemplos/features/portfolio/domain/portfolio.dart';
import 'package:ejemplos/features/portfolio/domain/photo.dart';
import 'package:ejemplos/features/settings/presentation/settings_page.dart';
import 'package:ejemplos/core/widgets/app_text.dart';
import 'package:ejemplos/features/portfolio/domain/contact.dart';
import 'package:ejemplos/features/auth/domain/auth_repository.dart';
import 'package:ejemplos/features/auth/presentation/providers.dart';

class LocalStore extends AppStore {
  LocalStore(Box<dynamic> box) : super(box, null, null);
  String current = 'student';
  @override
  String? get uid => current;
}

void main() {
  Record profile() => {
    'name': 'Estudiante de prueba',
    'level': 'Pregrado',
    'technologies': ['Flutter', 'Dart'],
    'summary': 'Resumen',
    'github': '',
    'status': 'active',
    'available': true,
  };
  test('HU02 límites de portafolio y GitHub', () {
    expect(PortfolioValidation.profile(profile()), isNull);
    expect(PortfolioValidation.profile({...profile(), 'name': ''}), isNotNull);
    expect(
      PortfolioValidation.profile({...profile(), 'summary': 'x' * 301}),
      isNotNull,
    );
    expect(
      PortfolioValidation.profile({
        ...profile(),
        'technologies': List.generate(16, (i) => 't$i'),
      }),
      isNotNull,
    );
    expect(
      PortfolioValidation.profile({
        ...profile(),
        'github': 'https://github.com.evil/a',
      }),
      isNotNull,
    );
  });
  test('HU03 categorías, longitudes y enlaces HTTPS', () {
    final p = <String, dynamic>{
      'title': 'Proyecto',
      'description': 'Descripción',
      'category': 'Investigación',
      'technologies': ['Dart'],
      'url': 'https://example.org',
      'article': 'https://example.org/paper',
    };
    expect(PortfolioValidation.project(p), isNull);
    for (final invalid in [
      {'title': 'x' * 81},
      {'description': 'x' * 501},
      {'technologies': <String>[]},
      {'category': 'Otra'},
      {'article': 'http://example.org'},
    ]) {
      expect(PortfolioValidation.project({...p, ...invalid}), isNotNull);
    }
  });
  test('HU04 imagen cuadrada comprimida y entradas inválidas', () {
    final bytes = Uint8List.fromList(
      img.encodePng(img.Image(width: 1200, height: 600)),
    );
    final result = squarePhoto(bytes),
        decoded = img.decodeJpg(squarePhoto(bytes))!;
    expect(decoded.width, decoded.height);
    expect(result.length, lessThanOrEqualTo(1024 * 1024));
    expect(() => squarePhoto(Uint8List(3)), throwsArgumentError);
  });
  test('HU05 combina todos los filtros y excluye suspendidos', () {
    expect(
      const TalentFilter(
        query: 'estudiante',
        technologies: ['Flutter'],
        level: 'Pregrado',
        available: true,
      ).matches(profile()),
      isTrue,
    );
    expect(
      const TalentFilter(technologies: ['Flutter', 'Python'])
          .matches(profile()),
      isFalse,
    );
    expect(const TalentFilter(level: 'Posgrado').matches(profile()), isFalse);
    expect(
      const TalentFilter().matches({...profile(), 'status': 'suspended'}),
      isFalse,
    );
  });
  test('HU06 contacto privado por defecto en los datos del formulario', () {
    expect(
      contactUris({'email': 'privado@example.org', 'phone': '123'}),
      isEmpty,
    );
    final uris = contactUris({
      'shareEmail': true,
      'email': 'publico@example.org',
      'phone': '123',
    });
    expect(uris, hasLength(1));
    expect(uris.single.scheme, 'mailto');
    expect(
      uris.single.queryParameters['subject'],
      'Inter\u00e9s en tu perfil en Llank\u2019ay',
    );
    expect(
      contactUris({'sharePhone': true, 'phone': '+51999999999'}).single.scheme,
      'tel',
    );
  });
  test('HU07 conflictos conservan la versi\u00f3n m\u00e1s reciente y las eliminaciones', () {
    final op = <String, dynamic>{
      'uid': 'company',
      'id': 'company_student',
      'collection': 'favorites',
      'delete': true,
      'data': <String, dynamic>{},
      'updatedAt': 20,
    };
    final removed = resolvePending({
      'ownerId': 'company',
      'profileId': 'student',
      'savedAt': 1,
      'updatedAt': 10,
    }, op)!;
    expect(removed.data['deleted'], true);
    expect(removed.data['updatedAt'], 20);
    expect(
      resolvePending(removed.data, {
        ...op,
        'delete': false,
        'data': {'deleted': false},
        'updatedAt': 15,
      }),
      isNull,
    );
    expect(
      resolvePending(removed.data, {
        ...op,
        'delete': false,
        'data': {'deleted': false},
        'updatedAt': 30,
      })!.data['deleted'],
      false,
    );
    final project = resolvePending(
      {'status': 'active', 'updatedAt': 1},
      {...op, 'collection': 'projects'},
    )!;
    expect(project.data['status'], 'deleted');
  });
  group('HU07/HU08 persistencia y aislamiento', () {
    late Directory directory;
    late Box<dynamic> box;
    late LocalStore store;
    setUp(() async {
      directory = await Directory.systemTemp.createTemp('llankay_test_');
      Hive.init(directory.path);
      box = await Hive.openBox<dynamic>('cache');
      store = LocalStore(box);
    });
    test(
      'HU07 cache publica conserva solo los 50 perfiles mas recientes',
      () async {
        for (var i = 0; i < 60; i++) {
          await store.cache('profiles/p$i', {
            'id': 'p$i',
            'name': 'Synthetic $i',
            'status': 'active',
          });
        }
        expect(store.cachedProfiles, hasLength(50));
        expect(store.cachedProfiles.first['id'], 'p59');
        expect(store.cached('profiles/p0'), isNull);
      },
    );
    tearDown(() async {
      store.dispose();
      await box.close();
      await directory.delete(recursive: true);
    });
    test(
      'cola persiste, lectura usa última versión local y no mezcla cuentas',
      () async {
        await store.put('profiles', 'student', profile());
        await store.put('profiles', 'student', {
          ...profile(),
          'name': 'Cambio más reciente',
        });
        expect(store.pending, 2);
        expect(
          (await store.get('profiles', 'student'))!['name'],
          'Cambio más reciente',
        );
        await store.cache('profiles/student/private/contact', {
          'email': 'privado@example.org',
        });
        store.current = 'company';
        expect(store.pending, 0);
        expect(store.cached('profiles/student/private/contact'), isNull);
        store.current = 'student';
        await box.flush();
        expect(store.pending, 2);
      },
    );
    test(
      'proyectos pendientes aparecen offline y la eliminación los quita',
      () async {
        await store.put('projects', 'student_0', {
          'ownerId': 'student',
          'title': 'Proyecto',
          'status': 'active',
        });
        expect(await store.projects('student'), hasLength(1));
        await store.put('projects', 'student_0', {}, delete: true);
        expect(await store.projects('student'), isEmpty);
      },
    );
    test(
      'favoritos mantienen el orden y sobreviven al cierre de Hive',
      () async {
        await store.cache('favorites', {
          'ids': ['nuevo', 'anterior'],
        });
        await box.flush();
        store.dispose();
        await box.close();
        box = await Hive.openBox<dynamic>('cache');
        store = LocalStore(box);
        expect(store.cached('favorites')!['ids'], ['nuevo', 'anterior']);
      },
    );
  });
  test('HU09 rutas del administrador bloqueadas para otros roles', () {
    // Route guards are covered with concrete roles in widget_test; rules tested separately in emulator.
    expect(
      redirectFor(const Session('student', UserRole.student), '/admin'),
      '/student/profile',
    );
    expect(
      redirectFor(const Session('company', UserRole.company), '/admin'),
      '/search',
    );
    expect(
      redirectFor(const Session('admin', UserRole.admin), '/admin'),
      isNull,
    );
  });
  test('HU10 idioma, tema y accesibilidad persisten', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = Preferences(await SharedPreferences.getInstance());
    await preferences.setLanguage('qu');
    await preferences.setTheme(ThemeMode.dark);
    await preferences.setScale(1.4);
    final restored = Preferences(await SharedPreferences.getInstance());
    expect(restored.language, 'qu');
    expect(restored.theme, ThemeMode.dark);
    expect(restored.scale, 1.4);
    expect(quechua['Cerrar sesión'], 'Lluqsiy');
  });
}
