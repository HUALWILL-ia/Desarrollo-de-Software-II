import 'app_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers.dart';
import '../../features/portfolio/presentation/providers.dart';
import '../../features/auth/domain/auth_repository.dart';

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
      appBar: AppBar(title: AppText(title), actions: actions),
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
      bottomNavigationBar: SafeArea(
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            IconButton(
              tooltip: 'Explorar',
              icon: const Icon(Icons.search),
              onPressed: () => context.go('/search'),
            ),
            if (role == UserRole.student || role == UserRole.company)
              IconButton(
                tooltip: role == UserRole.company
                    ? 'Mis ofertas de pr\u00e1cticas'
                    : 'Pr\u00e1cticas cercanas',
                icon: const Icon(Icons.work_outline),
                onPressed: () => context.go('/internships'),
              ),
            if (role == UserRole.student)
              IconButton(
                tooltip: 'Portafolio',
                icon: const Icon(Icons.person_outline),
                onPressed: () => context.go('/student/profile'),
              ),
            if (role == UserRole.company)
              IconButton(
                tooltip: 'Favoritos',
                icon: const Icon(Icons.bookmark_outline),
                onPressed: () => context.go('/favorites'),
              ),
            if (role == UserRole.admin)
              IconButton(
                tooltip: 'Moderación',
                icon: const Icon(Icons.admin_panel_settings_outlined),
                onPressed: () => context.go('/admin'),
              ),
            IconButton(
              tooltip: 'Ajustes',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () => context.go('/settings'),
            ),
          ],
        ),
      ),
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
