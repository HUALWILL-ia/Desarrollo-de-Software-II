import 'dart:async';

import 'package:llankay/features/auth/domain/auth_repository.dart';
import 'package:llankay/features/auth/presentation/providers.dart';
import 'package:llankay/features/comments/data/comment_repository.dart';
import 'package:llankay/features/comments/domain/comment.dart';
import 'package:llankay/features/comments/presentation/comments_sheet.dart';
import 'package:llankay/features/comments/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Fuente en memoria que se comporta como el stream de Firestore.
class _FakeComments implements CommentSource {
  final _items = <Comment>[];
  final _controller = StreamController<List<Comment>>.broadcast();
  int _next = 0;

  void _emit() => _controller.add(
    [..._items]..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );

  void seed(Comment c) => _items.add(c);

  @override
  Stream<List<Comment>> watch(String projectId) async* {
    yield [..._items];
    yield* _controller.stream;
  }

  @override
  Future<void> add({
    required String projectId,
    required String projectOwnerId,
    required String authorId,
    required String authorName,
    required String authorRole,
    required String text,
  }) async {
    _items.add(
      Comment(
        id: 'n${_next++}',
        projectId: projectId,
        projectOwnerId: projectOwnerId,
        authorId: authorId,
        authorName: authorName,
        authorRole: authorRole,
        text: text.trim(),
        createdAt: 1000 + _next,
        updatedAt: 1000 + _next,
      ),
    );
    _emit();
  }

  @override
  Future<int> count(String projectId) async => _items.length;
  @override
  Future<void> edit(String id, String text) async {}
  @override
  Future<void> delete(String id) async {
    _items.removeWhere((c) => c.id == id);
    _emit();
  }
}

Comment _comment(String id, String author, String role, String text) =>
    Comment(
      id: id,
      projectId: 'p1',
      projectOwnerId: 'student',
      authorId: author,
      authorName: 'Nombre $author',
      authorRole: role,
      text: text,
      createdAt: 1,
      updatedAt: 1,
    );

void main() {
  group('Comentarios · dominio', () {
    test('validación: vacío y más de 500 caracteres', () {
      expect(CommentValidation.text('   '), isNotNull);
      expect(CommentValidation.text('x' * 501), isNotNull);
      expect(CommentValidation.text('Buen trabajo'), isNull);
    });

    test('fecha relativa', () {
      final now = DateTime(2026, 12, 27, 12);
      int ago(Duration d) => now.subtract(d).millisecondsSinceEpoch;
      expect(commentDate(ago(const Duration(seconds: 10)), now: now), 'ahora');
      expect(
        commentDate(ago(const Duration(minutes: 5)), now: now),
        'hace 5 min',
      );
      expect(commentDate(ago(const Duration(hours: 3)), now: now), 'hace 3 h');
      expect(commentDate(ago(const Duration(days: 1)), now: now), 'ayer');
      expect(
        commentDate(DateTime(2026, 12, 2).millisecondsSinceEpoch, now: now),
        '2 dic 2026',
      );
    });

    test('rol visible y marca de editado', () {
      final c = Comment.fromMap('x', {
        'authorRole': 'company',
        'createdAt': 1,
        'updatedAt': 2,
      });
      expect(c.roleLabel, 'Empresa');
      expect(c.edited, isTrue);
    });
  });

  testWidgets('empresa comenta; el autor del proyecto puede borrar', (
    tester,
  ) async {
    final source = _FakeComments()
      ..seed(_comment('c0', 'otra', 'company', 'Comentario previo'));
    Future<void> open(Session session) async {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey(session.uid),
          overrides: [
            commentsProvider.overrideWithValue(source),
            authorNameProvider.overrideWithValue('Empresa Andina'),
            sessionProvider.overrideWith((ref) => Stream.value(session)),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: CommentsSheet(
                projectId: 'p1',
                projectOwnerId: 'student',
                projectTitle: 'App de turismo',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    // La empresa ve el comentario previo y publica uno nuevo.
    await open(const Session('company', UserRole.company));
    expect(find.text('Comentario previo'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '  Nos interesa  ');
    await tester.tap(find.byTooltip('Publicar'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Nos interesa'), findsOneWidget);
    expect(find.text('Empresa Andina'), findsOneWidget);

    // No puede modificar comentarios ajenos: solo el suyo tiene menú.
    expect(find.byTooltip('Opciones'), findsOneWidget);

    // El dueño del proyecto ve el menú en todos y puede borrar.
    await open(const Session('student', UserRole.student));
    expect(find.byTooltip('Opciones'), findsNWidgets(2));
    await tester.tap(find.byTooltip('Opciones').first);
    await tester.pumpAndSettle();
    expect(find.text('Editar'), findsNothing);
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(find.text('Comentario eliminado'), findsOneWidget);
  });
}
