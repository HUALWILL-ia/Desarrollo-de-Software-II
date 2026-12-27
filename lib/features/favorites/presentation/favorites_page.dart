import '../../../core/widgets/app_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_shell.dart';
import '../../portfolio/domain/portfolio.dart';
import '../../portfolio/presentation/providers.dart';

class FavoritesPage extends ConsumerStatefulWidget {
  const FavoritesPage({super.key});
  @override
  ConsumerState<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends ConsumerState<FavoritesPage> {
  late Future<List<Record>> loading;
  @override
  void initState() {
    super.initState();
    loading = load();
  }

  Future<List<Record>> load() async {
    final store = ref.read(storeProvider),
        db = ref.read(dbProvider),
        uid = ref.read(uidProvider)!;
    var ids = List<String>.from(store.cached('favorites')?['ids'] ?? []);
    if (db != null && store.pending == 0) {
      try {
        final result = await db
            .collection('favorites')
            .where('ownerId', isEqualTo: uid)
            .get();
        final data =
            result.docs
                .map((d) => d.data())
                .where((d) => d['deleted'] != true)
                .toList()
              ..sort(
                (a, b) => (b['savedAt'] as int).compareTo(a['savedAt'] as int),
              );
        ids = data.map((d) => d['profileId'] as String).toList();
        await store.cache('favorites', {'ids': ids});
      } catch (_) {}
    }
    final values = <Record>[];
    for (final id in ids) {
      final profile = await store.get('profiles', id);
      if (profile != null && profile['status'] == 'active') values.add(profile);
    }
    return values;
  }

  Future<void> remove(Record p) async {
    final store = ref.read(storeProvider), uid = ref.read(uidProvider)!;
    final id = p['id'] as String;
    final before = List<String>.from(store.cached('favorites')?['ids'] ?? []);
    final after = [...before]..remove(id);
    await store.cache('favorites', {'ids': after});
    await store.put('favorites', '${uid}_$id', {}, delete: true);
    if (!mounted) return;
    setState(() { loading = load(); });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const AppText('Perfil quitado'),
        action: SnackBarAction(
          label: 'Deshacer',
          onPressed: () async {
            await store.cache('favorites', {'ids': before});
            await store.put('favorites', '${uid}_$id', {
              'ownerId': uid,
              'profileId': id,
              'savedAt': DateTime.now().millisecondsSinceEpoch,
            });
            if (mounted) setState(() { loading = load(); });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AppShell(
    title: 'Favoritos',
    child: LoadView<List<Record>>(
      future: loading,
      retry: () => setState(() { loading = load(); }),
      builder: (profiles) => profiles.isEmpty
          ? const Center(child: AppText('Aún no guardaste perfiles'))
          : ListView(
              children: [
                for (final p in profiles)
                  ListTile(
                    title: Text(p['name'] as String),
                    subtitle: Text(p['level'] as String),
                    onTap: () => context.go('/profile/${p['id']}'),
                    trailing: IconButton(
                      tooltip: 'Quitar favorito',
                      icon: const Icon(Icons.bookmark_remove_outlined),
                      onPressed: () => remove(p),
                    ),
                  ),
              ],
            ),
    ),
  );
}
