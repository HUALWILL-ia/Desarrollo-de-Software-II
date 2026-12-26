import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../portfolio/presentation/providers.dart';
import '../../../core/data/app_store.dart';
import '../domain/internship.dart';

class OffersResult {
  const OffersResult(this.offers, {this.cached = false, this.savedAt});
  final List<Internship> offers;
  final bool cached;
  final int? savedAt;
}

class InternshipRepository {
  InternshipRepository(this.db, this.store);
  final FirebaseFirestore? db;
  final AppStore store;
  Future<OffersResult> list({String? ownerId}) async {
    final key = ownerId == null ? 'internships:open' : 'internships:mine';
    try {
      if (db == null) throw StateError('Firebase no configurado');
      Query<Map<String, dynamic>> query = db!
          .collection('internships')
          .where(
            ownerId == null ? 'status' : 'ownerId',
            isEqualTo: ownerId ?? 'open',
          )
          .orderBy(FieldPath.documentId)
          .limit(100);
      final offers = <Internship>[];
      QuerySnapshot<Map<String, dynamic>> page;
      do {
        page = await query
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 10));
        offers.addAll(
          page.docs.map((d) => Internship.fromJson(d.id, d.data())),
        );
        if (page.docs.isNotEmpty) {
          query = query.startAfterDocument(page.docs.last);
        }
      } while (page.docs.length == 100);
      final now = DateTime.now().millisecondsSinceEpoch;
      await store.cache(key, {
        'offers': offers
            .take(100)
            .map((o) => {'id': o.id, ...o.toJson()})
            .toList(),
        'savedAt': now,
      });
      return OffersResult(offers, savedAt: now);
    } on FirebaseException catch (e) {
      if (![
        'unavailable',
        'deadline-exceeded',
        'network-request-failed',
      ].contains(e.code)) {
        rethrow;
      }
      return _cached(key);
    } catch (e) {
      if (e is StateError && db == null) return _cached(key);
      if (e is! TimeoutException) rethrow;
      return _cached(key);
    }
  }

  OffersResult _cached(String key) {
    final data = store.cached(key);
    if (data == null) {
      throw StateError(
        'No hay ofertas guardadas. Conéctate e intenta nuevamente.',
      );
    }
    return OffersResult(
      (data['offers'] as List).map((v) {
        final row = Map<String, dynamic>.from(v as Map);
        return Internship.fromJson(row['id'] as String, row);
      }).toList(),
      cached: true,
      savedAt: data['savedAt'] as int?,
    );
  }

  String newId() {
    if (db == null) throw StateError('Firebase no configurado');
    return db!.collection('internships').doc().id;
  }

  Place? savedOrigin() {
    final data = store.cached('internship-origin');
    if (data == null) return null;
    try {
      final place = Place.fromJson(data);
      return place.valid ? place : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> rememberOrigin(Place? place) async {
    if (place == null) {
      await store.box.delete('${store.uid}:internship-origin');
    } else {
      if (!place.valid) throw ArgumentError('Invalid place');
      await store.cache('internship-origin', place.toJson());
    }
  }

  Future<Internship?> get(String id) async {
    if (db == null) throw StateError('Firebase no configurado');
    final doc = await db!.collection('internships').doc(id).get();
    return doc.exists ? Internship.fromJson(doc.id, doc.data()!) : null;
  }

  Future<Map<String, dynamic>?> company() async {
    if (db == null || store.uid == null) {
      throw StateError('Firebase no configurado');
    }
    return (await db!.collection('companies').doc(store.uid).get()).data();
  }

  Future<void> saveCompany(String name, Place place) async {
    if (name.trim().isEmpty || name.length > 100 || !place.valid) {
      throw ArgumentError('Completa el nombre, dirección y punto en el mapa.');
    }
    if (db == null || store.uid == null) {
      throw StateError('Inicia sesión con conexión');
    }
    await db!
        .collection('companies')
        .doc(store.uid)
        .set({
          'name': name.trim(),
          'place': place.toJson(),
          'updatedAt': DateTime.now().millisecondsSinceEpoch,
        })
        .timeout(const Duration(seconds: 10));
  }

  Future<void> save(Internship offer) async {
    final error = offer.validate();
    if (error != null) throw ArgumentError(error);
    if (db == null || store.uid == null || offer.ownerId != store.uid) {
      throw StateError('Acceso denegado');
    }
    final target = offer.id.isEmpty
        ? db!.collection('internships').doc()
        : db!.collection('internships').doc(offer.id);
    await db!
        .runTransaction((tx) async {
          final current = await tx.get(target);
          if (current.exists && current.data()?['ownerId'] != store.uid) {
            throw StateError('Acceso denegado');
          }
          tx.set(target, {
            ...offer.toJson(),
            if (current.exists) 'status': current.data()!['status'],
          });
        })
        .timeout(const Duration(seconds: 10));
  }

  Future<void> status(Internship offer, String status) async {
    if (db == null ||
        offer.ownerId != store.uid ||
        !['open', 'closed'].contains(status)) {
      throw StateError('Acceso denegado');
    }
    final target = db!.collection('internships').doc(offer.id);
    await db!
        .runTransaction((tx) async {
          final current = await tx.get(target);
          if (!current.exists || current.data()?['ownerId'] != store.uid) {
            throw StateError('Oferta no disponible');
          }
          tx.update(target, {
            'status': status,
            'updatedAt': DateTime.now().millisecondsSinceEpoch,
          });
        })
        .timeout(const Duration(seconds: 10));
  }
}

final internshipsProvider = Provider<InternshipRepository>(
  (ref) =>
      InternshipRepository(ref.watch(dbProvider), ref.watch(storeProvider)),
);
