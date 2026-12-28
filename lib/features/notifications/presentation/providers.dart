import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../portfolio/presentation/providers.dart';
import '../data/notice_repository.dart';
import '../domain/app_notice.dart';

final noticeSourceProvider = Provider<NoticeSource?>((ref) {
  final db = ref.watch(dbProvider);
  return db == null ? null : FirestoreNotices(db);
});

/// Un solo listener compartido por la campana y la pantalla de avisos.
final noticesProvider = StreamProvider<List<AppNotice>>((ref) {
  final uid = ref.watch(uidProvider);
  final source = ref.watch(noticeSourceProvider);
  if (uid == null || source == null) return Stream.value(const []);
  return source.watch(uid);
});

/// Avisos sin leer (de los últimos cargados).
final unreadProvider = Provider<int>(
  (ref) =>
      ref.watch(noticesProvider).asData?.value.where((n) => !n.read).length ??
      0,
);
