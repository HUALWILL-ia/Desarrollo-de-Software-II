import 'package:llankay/features/auth/domain/auth_repository.dart';
import 'package:llankay/features/auth/presentation/providers.dart';
import 'package:llankay/features/notifications/data/notice_repository.dart';
import 'package:llankay/features/notifications/domain/app_notice.dart';
import 'package:llankay/features/notifications/presentation/notifications_page.dart';
import 'package:llankay/features/notifications/presentation/providers.dart';
import 'package:llankay/features/portfolio/presentation/providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeNotices implements NoticeSource {
  _FakeNotices(this.items);
  final List<AppNotice> items;
  @override
  Stream<List<AppNotice>> watch(String uid) => Stream.value(items);
  @override
  Future<void> markRead(Iterable<String> ids) async {}
  @override
  Future<void> delete(String id) async {}
}

AppNotice _n(String id, String type, {bool read = false}) => AppNotice(
  id: id,
  type: type,
  senderName: 'Empresa Andina',
  targetId: 'x',
  read: read,
  createdAt: 1,
);

void main() {
  group('Avisos · datos', () {
    test('no se avisa al comentar el proyecto propio', () {
      expect(
        commentNoticeData(
          commentId: 'c1',
          projectId: 'p',
          projectOwnerId: 'ana',
          authorId: 'ana',
          authorName: 'Ana',
          createdAt: 1,
        ),
        isNull,
      );
      final data = commentNoticeData(
        commentId: 'c1',
        projectId: 'p',
        projectOwnerId: 'ana',
        authorId: 'empresa',
        authorName: 'Empresa',
        createdAt: 1,
      )!;
      expect(data['ownerId'], 'ana');
      expect(data['refId'], 'c1');
      expect(data['read'], isFalse);
    });

    test('favorito: refId igual al id del favorito (empresa_perfil)', () {
      final data = favoriteNoticeData(
        companyId: 'emp',
        companyName: 'Empresa',
        profileId: 'ana',
        createdAt: 1,
      );
      expect(data['refId'], 'emp_ana');
      expect(data['ownerId'], 'ana');
      expect(data['targetId'], 'ana');
    });

    test('mensajes', () {
      expect(_n('a', 'comment').message, 'Empresa Andina comentó tu proyecto');
      expect(
        _n('b', 'favorite').message,
        'Empresa Andina guardó tu perfil en favoritos',
      );
    });
  });

  testWidgets('la campana cuenta solo los avisos sin leer', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          noticeSourceProvider.overrideWithValue(
            _FakeNotices([
              _n('1', 'comment'),
              _n('2', 'favorite'),
              _n('3', 'comment', read: true),
            ]),
          ),
          uidProvider.overrideWithValue('ana'),
          sessionProvider.overrideWith(
            (ref) => Stream.value(const Session('ana', UserRole.student)),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(appBar: AppBar(actions: const [NotificationBell()])),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Avisos: 2 sin leer'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });
}
