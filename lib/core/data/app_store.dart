import 'dart:async';

import 'sync_policy.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:hive/hive.dart';

import '../../features/notifications/domain/app_notice.dart';
import '../../features/portfolio/domain/portfolio.dart';

/// User-scoped durable outbox. Public profile cache is bounded to 50 entries.
class AppStore extends ChangeNotifier {
  AppStore(this.box, this.db, this.auth) {
    timer = Timer.periodic(const Duration(seconds: 10), (_) => sync());
  }
  final Box<dynamic> box;
  final FirebaseFirestore? db;
  final FirebaseAuth? auth;
  Timer? timer;
  bool offline = false, syncing = false;
  String? syncError;
  DocumentSnapshot<Map<String, dynamic>>? cursor;
  bool catalogMore = true;
  final List<Record> catalog = [];
  int catalogEpoch = 0;
  String? get uid => auth?.currentUser?.uid;

  /// Nombre con el que se firman los avisos (el del registro).
  String senderName() {
    final name = auth?.currentUser?.displayName?.trim() ?? '';
    return name.isEmpty ? 'Una empresa' : name;
  }
  List<Record> get cachedProfiles => List<Record>.from(
    (box.get('profiles', defaultValue: <dynamic>[]) as List).map(
      (v) => Map<String, dynamic>.from(v as Map),
    ),
  );
  List<Record> get queue => List<Record>.from(
    (box.get('outbox', defaultValue: <dynamic>[]) as List).map(
      (v) => Map<String, dynamic>.from(v as Map),
    ),
  );
  int get pending => queue.where((p) => p['uid'] == uid).length;
  Record? cached(String key) {
    if (RegExp(r'^profiles/[^/]+$').hasMatch(key)) {
      final matches = cachedProfiles.where((p) => p['id'] == key.substring(9));
      return matches.isEmpty ? null : matches.first;
    }
    final value = box.get('$uid:$key');
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  Future<void> cache(String key, Record value) async {
    if (RegExp(r'^profiles/[^/]+$').hasMatch(key)) {
      final id = key.substring(9);
      await box.put(
        'profiles',
        [
          {...value, 'id': id},
          ...cachedProfiles.where((p) => p['id'] != id),
        ].take(50).toList(),
      );
    } else {
      await box.put('$uid:$key', value);
    }
    notifyListeners();
  }

  Future<List<Record>> profiles({bool more = false}) async {
    if (db == null) {
      catalogMore = false;
      offline = true;
      return cachedProfiles;
    }
    try {
      if (!more) {
        catalogEpoch++;
        cursor = null;
        catalog.clear();
      }
      final epoch = catalogEpoch;
      Query<Map<String, dynamic>> query = db!
          .collection('profiles')
          .where('status', isEqualTo: 'active')
          .orderBy(FieldPath.documentId)
          .limit(20);
      if (cursor != null) query = query.startAfterDocument(cursor!);
      final result = await query
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 8));
      if (epoch != catalogEpoch) return [...catalog];
      catalogMore = result.docs.length == 20;
      if (result.docs.isNotEmpty) cursor = result.docs.last;
      for (final doc in result.docs) {
        final record = <String, dynamic>{...doc.data(), 'id': doc.id};
        catalog.removeWhere((p) => p['id'] == doc.id);
        catalog.add(record);
        await cache('profiles/${doc.id}', record);
      }
      offline = false;
      notifyListeners();
      return [...catalog];
    } catch (_) {
      offline = true;
      notifyListeners();
      return cachedProfiles;
    }
  }

  Future<Record?> get(String collection, String id) async {
    final key = '$collection/$id';
    final pendingChanges = queue
        .where(
          (o) =>
              o['uid'] == uid && o['collection'] == collection && o['id'] == id,
        )
        .toList();
    if (pendingChanges.isNotEmpty) {
      final last = pendingChanges.last;
      return last['delete'] == true
          ? null
          : <String, dynamic>{
              ...Map<String, dynamic>.from(last['data'] as Map),
              'id': id,
              'updatedAt': last['updatedAt'],
            };
    }
    if (db != null) {
      try {
        final doc = await db!
            .collection(collection)
            .doc(id)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 8));
        if (!doc.exists) {
          await invalidate(collection, id);
          return null;
        }
        final data = <String, dynamic>{...doc.data()!, 'id': id};
        await cache(key, data);
        return data;
      } on FirebaseException catch (e) {
        if (e.code == 'permission-denied') {
          await invalidate(collection, id);
          return null;
        }
      } catch (_) {
        offline = true;
      }
    }
    return cached(key);
  }

  Future<void> put(
    String collection,
    String id,
    Record data, {
    bool delete = false,
  }) async {
    if (uid == null) throw StateError('Inicia sesión para guardar');
    final operation = <String, dynamic>{
      'uid': uid,
      'collection': collection,
      'id': id,
      'data': collection == 'favorites' ? {...data, 'deleted': false} : data,
      'delete': delete,
      'updatedAt': DateTime.now().millisecondsSinceEpoch,
    };
    await box.put('outbox', [...queue, operation]);
    if (!delete) {
      await cache('$collection/$id', {
        ...data,
        'id': id,
        'updatedAt': operation['updatedAt'],
      });
    }
    notifyListeners();
    await sync();
  }

  /// Con la app en segundo plano (por ejemplo, mientras la cámara está
  /// abierta) Android corta los streams de Firestore con UNAVAILABLE. Un
  /// intento de sincronizar en ese momento mostraría «Sin conexión» sin serlo;
  /// se espera a que la app vuelva al frente.
  bool get _inBackground {
    try {
      final state = WidgetsBinding.instance.lifecycleState;
      return state != null && state != AppLifecycleState.resumed;
    } catch (_) {
      return false; // Pruebas sin binding de Flutter.
    }
  }

  Future<void> sync() async {
    // Sin correo verificado las reglas rechazan todo: no tiene sentido intentar.
    final verified = auth?.currentUser?.emailVerified ?? false;
    if (syncing || db == null || uid == null || !verified || _inBackground) {
      return;
    }
    syncing = true;
    try {
      if (pending == 0) {
        await db!
            .collection('profiles')
            .where('status', isEqualTo: 'active')
            .limit(1)
            .get(const GetOptions(source: Source.server))
            .timeout(const Duration(seconds: 8));
      }
      for (final operation in queue.where((o) => o['uid'] == uid).toList()) {
        final target = db!
            .collection(operation['collection'] as String)
            .doc(operation['id'] as String);
        // Fase 5: al guardar un perfil en favoritos se avisa al estudiante,
        // una sola vez por empresa y perfil (id determinista f_empresa_perfil).
        final favorite =
            operation['collection'] == 'favorites' &&
            operation['delete'] != true;
        final noticeRef = favorite
            ? db!.collection('notifications').doc('f_${operation['id']}')
            : null;
        await db!
            .runTransaction((transaction) async {
              final current = await transaction.get(target);
              final notified = noticeRef == null
                  ? true
                  : (await transaction.get(noticeRef)).exists;
              final decision = resolvePending(current.data(), operation);
              if (decision != null) {
                if (decision.delete) {
                  transaction.delete(target);
                } else {
                  transaction.set(target, decision.data);
                  if (!notified && decision.data['deleted'] != true) {
                    transaction.set(
                      noticeRef,
                      favoriteNoticeData(
                        companyId: uid!,
                        companyName: senderName(),
                        profileId: decision.data['profileId'] as String,
                        createdAt: operation['updatedAt'] as int,
                      ),
                    );
                  }
                }
              }
            })
            .timeout(const Duration(seconds: 8));
        final next = queue;
        final index = next.indexWhere(
          (o) =>
              o['uid'] == operation['uid'] &&
              o['collection'] == operation['collection'] &&
              o['id'] == operation['id'] &&
              o['updatedAt'] == operation['updatedAt'],
        );
        if (index >= 0) next.removeAt(index);
        await box.put('outbox', next);
      }
      offline = false;
      syncError = null;
    } on FirebaseException catch (e) {
      debugPrint('Sincronización: ${e.code} ${e.message}');
      offline = e.code != 'permission-denied';
      syncError = e.code == 'permission-denied'
          ? 'Acceso denegado al sincronizar. Revisa permisos o estado del perfil.'
          : 'No se pudo sincronizar. Reintenta con conexión.';
    } catch (e) {
      debugPrint('Sincronización: $e');
      offline = true;
      syncError = 'No se pudo sincronizar. Los cambios siguen guardados en este dispositivo.';
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  Future<List<Record>> projects(String owner) async {
    if (db == null) {
      return overlayProjects(
        (box.get('$uid:projects:$owner', defaultValue: <dynamic>[]) as List)
            .map((v) => Map<String, dynamic>.from(v as Map))
            .toList(),
        owner,
      );
    }
    try {
      final result = await db!
          .collection('projects')
          .where('ownerId', isEqualTo: owner)
          .where(
            'status',
            whereIn: owner == uid
                ? ['active', 'hidden', 'suspended']
                : ['active'],
          )
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 8));
      final values = result.docs
          .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
          .toList();
      await box.put('$uid:projects:$owner', values);
      return overlayProjects(
        values,
        owner,
      ).where((p) => p['status'] == 'active' || owner == uid).toList();
    } catch (_) {
      return overlayProjects(
        (box.get('$uid:projects:$owner', defaultValue: <dynamic>[]) as List)
            .map((v) => Map<String, dynamic>.from(v as Map))
            .toList(),
        owner,
      ).where((p) => p['status'] == 'active' || owner == uid).toList();
    }
  }

  Future<void> invalidate(String collection, String id) async {
    await box.delete('$uid:$collection/$id');
    if (collection == 'profiles') {
      await box.put(
        'profiles',
        cachedProfiles.where((p) => p['id'] != id).toList(),
      );
      catalog.removeWhere((p) => p['id'] == id);
    }
    notifyListeners();
  }

  List<Record> overlayProjects(List<Record> values, String owner) {
    final merged = {for (final p in values) p['id']: p};
    for (final op in queue.where(
      (o) => o['uid'] == uid && o['collection'] == 'projects',
    )) {
      final data = Map<String, dynamic>.from(op['data'] as Map);
      if (op['delete'] == true) {
        merged.remove(op['id']);
      } else if (data['ownerId'] == owner) {
        merged[op['id']] = {...data, 'id': op['id']};
      }
    }
    return merged.values.toList();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }
}
