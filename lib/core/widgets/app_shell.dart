import 'app_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers.dart';
import '../../features/portfolio/presentation/providers.dart';
import '../../features/auth/domain/auth_repository.dart';
import '../../features/notifications/presentation/notifications_page.dart';

class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.title,
    required this.child,
    this.actions,
  });
  final String title;
  final Widget child;
  final List<Widget>? actions;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final store = ref.watch(storeProvider);
    final role = ref.watch(sessionProvider).asData?.value?.role;
    return Scaffold(
      appBar: AppBar(
        title: AppText(title),
        actions: [...?actions, const NotificationBell()],
      ),
      body: Column(
        children: [
          ListenableBuilder(
            listenable: store,
            builder: (_, _) => Column(
              children: [
                if (store.offline)
                  MaterialBanner(
                    content: const Text(
                      'Sin conexión · Mostrando datos guardados',
                    ),
                    actions: [
                      TextButton(
                        onPressed: store.sync,
                        child: const AppText('Reintentar'),
                      ),
                    ],
                  ),
                if (store.syncError != null)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Text(store.syncError!),
                  ),
                if (store.pending > 0)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: AppText(
                      'Pendiente de sincronizar: ${store.pending}',
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: child,
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _Navigation(role: role),
    );
  }
}

void notice(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: AppText(message)));
Future<bool> confirm(BuildContext context, String message) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: AppText(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const AppText('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const AppText('Confirmar'),
          ),
        ],
      ),
    ) ??
    false;

class LoadView<T> extends StatelessWidget {
  const LoadView({
    super.key,
    required this.future,
    required this.builder,
    required this.retry,
  });
  final Future<T> future;
  final Widget Function(T) builder;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppText('No se pudieron cargar los datos'),
              TextButton(onPressed: retry, child: const AppText('Reintentar')),
            ],
          ),
        );
      }
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      return builder(snapshot.data as T);
    },
  );
}

class _Navigation extends StatelessWidget {
  const _Navigation({required this.role});
  final UserRole? role;
  @override
  Widget build(BuildContext context) {
    final items = <(String, String, IconData)>[
      ('/search', 'Explorar', Icons.search),
      if (role == UserRole.student || role == UserRole.company)
        (
          '/internships',
          role == UserRole.company ? 'Ofertas' : 'Prácticas',
          Icons.work_outline,
        ),
      if (role == UserRole.student)
        ('/student/profile', 'Portafolio', Icons.person_outline),
      if (role == UserRole.company)
        ('/favorites', 'Favoritos', Icons.bookmark_outline),
      if (role == UserRole.admin)
        ('/admin', 'Panel', Icons.admin_panel_settings_outlined),
      ('/settings', 'Ajustes', Icons.settings_outlined),
    ];
    final path = GoRouterState.of(context).uri.path;
    var index = items.indexWhere(
      (i) =>
          path == i.$1 ||
          (i.$1 == '/internships' && path.startsWith('/company/')) ||
          (i.$1 == '/student/profile' && path.startsWith('/student/')),
    );
    if (index < 0) index = 0;
    return NavigationBar(
      selectedIndex: index,
      onDestinationSelected: (i) => context.go(items[i].$1),
      destinations: items
          .map((i) => NavigationDestination(icon: Icon(i.$3), label: i.$2))
          .toList(),
    );
  }
}
