import '../../../core/widgets/profile_avatar.dart';
import '../../../core/widgets/section_banner.dart';
import '../../../core/widgets/app_text.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_shell.dart';
import '../../portfolio/domain/portfolio.dart';
import '../../portfolio/presentation/providers.dart';

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});
  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  late Future<List<Record>> loading;
  final query = TextEditingController(), tech = TextEditingController();
  String? level;
  bool available = false;
  Timer? debounce;
  StreamSubscription<dynamic>? live;
  String search = '';
  int limit = 20;
  int requestVersion = 0;
  int get activeFilters =>
      tags(tech.text).length + (level == null ? 0 : 1) + (available ? 1 : 0);
  Future<List<Record>> findMatches({bool more = false}) async {
    final version = ++requestVersion, store = ref.read(storeProvider);
    final filter = TalentFilter(
      query: search,
      technologies: tags(tech.text),
      level: level,
      available: available,
    );
    var values = await store.profiles(more: more);
    while (version == requestVersion &&
        !store.offline &&
        store.catalogMore &&
        values.where(filter.matches).length < limit) {
      values = await store.profiles(more: true);
    }
    return values;
  }

  @override
  void initState() {
    super.initState();
    loading = findMatches();
    live = ref
        .read(dbProvider)
        ?.collection('profiles')
        .where('status', isEqualTo: 'active')
        .limit(20)
        .snapshots()
        .listen((_) {
          if (mounted) {
            setState(() { loading = findMatches(); });
          }
        }, onError: (_) {});
  }

  @override
  void dispose() {
    debounce?.cancel();
    live?.cancel();
    query.dispose();
    tech.dispose();
    super.dispose();
  }

  void clear() {
    query.clear();
    tech.clear();
    setState(() {
      search = '';
      level = null;
      available = false;
      limit = 20;
      loading = findMatches();
    });
  }

  Future<void> filters() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              24,
              24,
              24,
              24 + MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppText('Filtros', style: TextStyle(fontSize: 24)),
                DropdownButtonFormField<String>(
                  initialValue: level,
                  decoration: const InputDecoration(
                    labelText: 'Nivel académico',
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: AppText('Todos'),
                    ),
                    ...[
                      'Pregrado',
                      'Posgrado',
                    ].map((s) => DropdownMenuItem(value: s, child: Text(s))),
                  ],
                  onChanged: (v) => update(() => level = v),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: tech,
                  decoration: const InputDecoration(
                    labelText: 'Tecnologías separadas por comas',
                  ),
                ),
                SwitchListTile(
                  title: const AppText('Disponible ahora'),
                  value: available,
                  onChanged: (v) => update(() => available = v),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const AppText('Ver resultados'),
                ),
                TextButton(
                  onPressed: () {
                    clear();
                    Navigator.pop(context);
                  },
                  child: const AppText('Limpiar filtros'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted) {
      setState(() {
        limit = 20;
        loading = findMatches();
      });
    }
  }

  @override
  Widget build(BuildContext context) => AppShell(
    title: 'Descubrir talento',
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: TextField(
            controller: query,
            decoration: InputDecoration(
              hintText: 'Tecnología, nombre o habilidad',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                tooltip:
                    'Filtros activos: ${tags(tech.text).length + (level == null ? 0 : 1) + (available ? 1 : 0)}',
                onPressed: filters,
                icon: Badge(
                  isLabelVisible: activeFilters > 0,
                  label: Text('$activeFilters'),
                  child: const Icon(Icons.tune),
                ),
              ),
            ),
            onChanged: (value) {
              debounce?.cancel();
              debounce = Timer(
                const Duration(milliseconds: 300),
                () => setState(() {
                  search = value;
                  limit = 20;
                  loading = findMatches();
                }),
              );
            },
          ),
        ),
        Expanded(
          child: LoadView<List<Record>>(
            future: loading,
            retry: () => setState(() { loading = findMatches(); }),
            builder: (profiles) {
              final values = profiles
                  .where(
                    TalentFilter(
                      query: search,
                      technologies: tags(tech.text),
                      level: level,
                      available: available,
                    ).matches,
                  )
                  .toList();
              if (values.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppText('No encontramos perfiles con esos filtros'),
                      if (ref.read(storeProvider).catalogMore)
                        TextButton(
                          onPressed: () =>
                              setState(() { loading = findMatches(more: true); }),
                          child: const AppText('Cargar más'),
                        ),
                      TextButton(
                        onPressed: clear,
                        child: const AppText('Limpiar filtros'),
                      ),
                    ],
                  ),
                );
              }
              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  const SectionBanner(
                    eyebrow: 'Conecta con talento UNSAAC',
                    title: 'Personas que crean soluciones',
                    description: 'Explora proyectos y habilidades. Usa los filtros para encontrar perfiles que encajen con tu equipo.',
                    icon: Icons.people_outline,
                  ),
                  const Text(
                    'Talento destacado',
                    style: TextStyle(fontSize: 22),
                  ),
                  for (final p in values.take(limit))
                    Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(16),
                        leading: ProfileAvatar(
                          name: p['name'] as String? ?? '',
                          url: p['photo'] as String? ?? '',
                          size: 52,
                        ),
                        title: Text(p['name'] as String),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            AppText('${p['level']} · UNSAAC'),
                            Wrap(
                              spacing: 6,
                              children:
                                  List<String>.from(p['technologies'] ?? [])
                                      .take(3)
                                      .map((s) => Chip(label: Text(s)))
                                      .toList(),
                            ),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => context.go('/profile/${p['id']}'),
                      ),
                    ),
                  if (values.length > limit ||
                      ref.read(storeProvider).catalogMore)
                    TextButton(
                      onPressed: () => setState(() {
                        limit += 20;
                        loading = findMatches(more: true);
                      }),
                      child: const AppText('Cargar más'),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}
