import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/backend.dart';
import '../../portfolio/presentation/providers.dart';
import '../data/comment_repository.dart';

/// `null` sin Firebase: la pantalla lo explica en lugar de simular datos.
final commentsProvider = Provider<CommentSource?>((ref) {
  final db = ref.watch(dbProvider);
  return db == null ? null : FirestoreComments(db);
});

/// Nombre con el que firma el usuario (el del registro).
final authorNameProvider = Provider<String>(
  (ref) => Backend.enabled
      ? (FirebaseAuth.instance.currentUser?.displayName ?? '').trim()
      : '',
);
