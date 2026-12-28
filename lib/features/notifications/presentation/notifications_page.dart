import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_shell.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/providers.dart';
import '../../comments/domain/comment.dart';
import '../domain/app_notice.dart';
import 'providers.dart';

/// Campana de la barra superior con el número de avisos sin leer.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider).asData?.value;
    if (session == null ||
        !session.verified ||
        session.role == UserRole.admin ||
        ref.watch(noticeSourceProvider) == null) {
      return const SizedBox.shrink();
    }
    final unread = ref.watch(unreadProvider);
    return IconButton(
      tooltip: unread == 0 ? 'Avisos' : 'Avisos: $unread sin leer',
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 9 ? '9+' : '$unread'),
        child: const Icon(Icons.notifications_outlined),
      ),
    );
  }
}

class NotificationsPage extends ConsumerWidget {
  const NotificationsPage({super.key});

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    AppNotice notice,
  ) async {
    if (!notice.read) {
      try {
        await ref.read(noticeSourceProvider)?.markRead([notice.id]);
      } catch (_) {}
    }
    if (!context.mounted) return;
    // Los dos tipos de aviso hablan del portafolio del estudiante.
    final role = ref.read(sessionProvider).asData?.value?.role;
    context.go(role == UserRole.student ? '/student/profile' : '/search');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(noticesProvider);
    final unread = ref.watch(unreadProvider);
    return AppShell(
      title: 'Avisos',
      actions: [
        if (unread > 0)
          TextButton(
            onPressed: () async {
              final ids = notices.asData?.value
                  .where((n) => !n.read)
                  .map((n) => n.id);
              try {
                if (ids != null) {
                  await ref.read(noticeSourceProvider)?.markRead(ids);
                }
              } catch (_) {
                if (context.mounted) {
                  notice(context, 'Necesitas conexión para esta acción');
                }
              }
            },
            child: const Text('Marcar leídos'),
          ),
      ],
      child: notices.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => const Center(
          child: Text('No se pudieron cargar los avisos'),
        ),
        data: (items) => items.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text(
                    'Aquí verás cuando una empresa guarde tu perfil o alguien '
                    'comente tus proyectos.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (context, i) {
                  final n = items[i];
                  final scheme = Theme.of(context).colorScheme;
                  return Dismissible(
                    key: ValueKey(n.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: scheme.errorContainer,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      child: Icon(
                        Icons.delete_outline,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                    onDismissed: (_) =>
                        ref.read(noticeSourceProvider)?.delete(n.id),
                    child: ListTile(
                      onTap: () => _open(context, ref, n),
                      leading: CircleAvatar(
                        backgroundColor: n.read
                            ? scheme.surfaceContainerHighest
                            : scheme.primaryContainer,
                        child: Icon(
                          n.type == 'comment'
                              ? Icons.forum_outlined
                              : Icons.bookmark_added_outlined,
                          color: n.read
                              ? scheme.onSurfaceVariant
                              : scheme.onPrimaryContainer,
                        ),
                      ),
                      title: Text(
                        n.message,
                        style: TextStyle(
                          fontWeight: n.read
                              ? FontWeight.normal
                              : FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(commentDate(n.createdAt)),
                      trailing: n.read
                          ? null
                          : Icon(Icons.circle, size: 10, color: scheme.primary),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
