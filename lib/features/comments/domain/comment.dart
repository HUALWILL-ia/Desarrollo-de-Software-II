/// Comentario sobre un proyecto publicado (colección `comments`).
///
/// Lo escriben estudiantes y empresas con el correo verificado. Se guardan el
/// nombre y el rol del autor para no leer otro documento por cada comentario;
/// las reglas comprueban que el rol coincide con `users/{uid}`.
class Comment {
  const Comment({
    required this.id,
    required this.projectId,
    required this.projectOwnerId,
    required this.authorId,
    required this.authorName,
    required this.authorRole,
    required this.text,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id, projectId, projectOwnerId, authorId, authorName, authorRole;
  final String text;
  final int createdAt, updatedAt;

  bool get edited => updatedAt > createdAt;

  factory Comment.fromMap(String id, Map<String, dynamic> data) => Comment(
    id: id,
    projectId: data['projectId'] as String? ?? '',
    projectOwnerId: data['projectOwnerId'] as String? ?? '',
    authorId: data['authorId'] as String? ?? '',
    authorName: data['authorName'] as String? ?? '',
    authorRole: data['authorRole'] as String? ?? '',
    text: data['text'] as String? ?? '',
    createdAt: data['createdAt'] as int? ?? 0,
    updatedAt: data['updatedAt'] as int? ?? 0,
  );

  /// Etiqueta visible del rol del autor.
  String get roleLabel => switch (authorRole) {
    'company' => 'Empresa',
    'student' => 'Estudiante',
    _ => '',
  };
}

abstract final class CommentValidation {
  static const maxLength = 500;

  static String? text(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Escribe un comentario';
    if (text.length > maxLength) {
      return 'Máximo $maxLength caracteres';
    }
    return null;
  }
}

/// Fecha corta y relativa: «hace 5 min», «ayer», «12 dic 2026».
String commentDate(int millis, {DateTime? now}) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis);
  final diff = (now ?? DateTime.now()).difference(date);
  if (diff.inMinutes < 1) return 'ahora';
  if (diff.inHours < 1) return 'hace ${diff.inMinutes} min';
  if (diff.inDays < 1) return 'hace ${diff.inHours} h';
  if (diff.inDays == 1) return 'ayer';
  const months = [
    'ene', 'feb', 'mar', 'abr', 'may', 'jun',
    'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
