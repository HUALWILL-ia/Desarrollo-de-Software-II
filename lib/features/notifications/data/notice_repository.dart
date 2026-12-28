import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/app_notice.dart';

abstract interface class NoticeSource {
  /// Últimos avisos del usuario, del más reciente al más antiguo.
  Stream<List<AppNotice>> watch(String uid);
  Future<void> markRead(Iterable<String> ids);
  Future<void> delete(String id);
}

class FirestoreNotices implements NoticeSource {
  FirestoreNotices(this.db);
  final FirebaseFirestore db;
  static const limit = 30;

  @override
  Stream<List<AppNotice>> watch(String uid) => db
      .collection('notifications')
      .where('ownerId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (s) => s.docs.map((d) => AppNotice.fromMap(d.id, d.data())).toList(),
      );

  @override
  Future<void> markRead(Iterable<String> ids) async {
    final batch = db.batch();
    for (final id in ids) {
      batch.update(db.collection('notifications').doc(id), {'read': true});
    }
    await batch.commit().timeout(const Duration(seconds: 8));
  }

  @override
  Future<void> delete(String id) => db
      .collection('notifications')
      .doc(id)
      .delete()
      .timeout(const Duration(seconds: 8));
}
