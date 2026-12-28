import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/comment.dart';

/// Acceso a los comentarios. La interfaz permite probar la pantalla sin
/// Firebase.
abstract interface class CommentSource {
  /// Comentarios activos de un proyecto, del más reciente al más antiguo.
  Stream<List<Comment>> watch(String projectId);

  Future<void> add({
    required String projectId,
    required String projectOwnerId,
    required String authorId,
    required String authorName,
    required String authorRole,
    required String text,
  });

  Future<void> edit(String id, String text);
  Future<void> delete(String id);
}

/// Los comentarios necesitan conexión: no pasan por la cola offline, porque
/// un comentario que aparece horas después pierde contexto.
class FirestoreComments implements CommentSource {
  FirestoreComments(this.db);
  final FirebaseFirestore db;

  static const limit = 50;
  static const timeout = Duration(seconds: 8);

  CollectionReference<Map<String, dynamic>> get _col =>
      db.collection('comments');

  @override
  Stream<List<Comment>> watch(String projectId) => _col
      .where('projectId', isEqualTo: projectId)
      .where('status', isEqualTo: 'active')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map(
        (s) => s.docs.map((d) => Comment.fromMap(d.id, d.data())).toList(),
      );

  @override
  Future<void> add({
    required String projectId,
    required String projectOwnerId,
    required String authorId,
    required String authorName,
    required String authorRole,
    required String text,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return _col.add({
      'projectId': projectId,
      'projectOwnerId': projectOwnerId,
      'authorId': authorId,
      'authorName': authorName,
      'authorRole': authorRole,
      'text': text.trim(),
      'status': 'active',
      'createdAt': now,
      'updatedAt': now,
    }).timeout(timeout);
  }

  @override
  Future<void> edit(String id, String text) => _col.doc(id).update({
    'text': text.trim(),
    'updatedAt': DateTime.now().millisecondsSinceEpoch,
  }).timeout(timeout);

  @override
  Future<void> delete(String id) => _col.doc(id).delete().timeout(timeout);
}
