/// Aviso dentro de la app (colección `notifications`).
///
/// Sin Cloud Functions (plan Spark) el aviso lo crea quien provoca el evento,
/// en la misma escritura que el evento: el comentario va en un *batch* y el
/// favorito en la transacción de sincronización. Las reglas usan `getAfter()`
/// para comprobar que el evento existe y es de quien firma el aviso.
class AppNotice {
  const AppNotice({
    required this.id,
    required this.type,
    required this.senderName,
    required this.targetId,
    required this.read,
    required this.createdAt,
  });

  final String id, type, senderName, targetId;
  final bool read;
  final int createdAt;

  factory AppNotice.fromMap(String id, Map<String, dynamic> d) => AppNotice(
    id: id,
    type: d['type'] as String? ?? '',
    senderName: d['senderName'] as String? ?? '',
    targetId: d['targetId'] as String? ?? '',
    read: d['read'] == true,
    createdAt: d['createdAt'] as int? ?? 0,
  );

  String get message => switch (type) {
    'comment' => '$senderName comentó tu proyecto',
    'favorite' => '$senderName guardó tu perfil en favoritos',
    _ => 'Tienes un aviso nuevo',
  };
}

/// Datos del aviso de un comentario nuevo. `null` si el autor comenta su
/// propio proyecto (no se avisa a uno mismo).
Map<String, dynamic>? commentNoticeData({
  required String commentId,
  required String projectId,
  required String projectOwnerId,
  required String authorId,
  required String authorName,
  required int createdAt,
}) => projectOwnerId == authorId
    ? null
    : {
        'ownerId': projectOwnerId,
        'type': 'comment',
        'senderId': authorId,
        'senderName': authorName,
        'targetId': projectId,
        'refId': commentId,
        'read': false,
        'createdAt': createdAt,
      };

/// Datos del aviso «una empresa guardó tu perfil». El id del favorito es
/// `empresa_perfil`, el mismo que exigen las reglas.
Map<String, dynamic> favoriteNoticeData({
  required String companyId,
  required String companyName,
  required String profileId,
  required int createdAt,
}) => {
  'ownerId': profileId,
  'type': 'favorite',
  'senderId': companyId,
  'senderName': companyName,
  'targetId': profileId,
  'refId': '${companyId}_$profileId',
  'read': false,
  'createdAt': createdAt,
};
