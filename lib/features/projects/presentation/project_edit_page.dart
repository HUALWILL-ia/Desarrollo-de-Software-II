import '../../../core/widgets/app_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_shell.dart';
import '../../portfolio/domain/portfolio.dart';
import '../../portfolio/presentation/providers.dart';

class ProjectEditPage extends ConsumerStatefulWidget {
  const ProjectEditPage({super.key, this.id});
  final String? id;
  @override
  ConsumerState<ProjectEditPage> createState() => _ProjectEditPageState();
}

class _ProjectEditPageState extends ConsumerState<ProjectEditPage> {
  final title = TextEditingController(),
      description = TextEditingController(),
      technologies = TextEditingController(),
      url = TextEditingController(),
      article = TextEditingController();
  String? category;
  bool busy = false;
  Record original = {};
  late Future<void> loading;
  @override
  void initState() {
    super.initState();
    loading = load();
  }

  Future<void> load() async {
    if (widget.id == null) return;
    original = await ref.read(storeProvider).get('projects', widget.id!) ?? {};
    title.text = original['title'] as String? ?? '';
    description.text = original['description'] as String? ?? '';
    technologies.text = List<String>.from(original['technologies'] ?? [])
        .join(', ');
    url.text = original['url'] as String? ?? '';
    article.text = original['article'] as String? ?? '';
    category = original['category'] as String?;
  }

  @override
  void dispose() {
    for (final c in [title, description, technologies, url, article]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    final uid = ref.read(uidProvider)!;
    final data = <String, dynamic>{
      'ownerId': uid,
      'title': title.text.trim(),
      'description': description.text.trim(),
      'technologies': tags(technologies.text),
      'category': category,
      'url': url.text.trim(),
      'article': category == 'Investigación' ? article.text.trim() : '',
      'status': original['status'] ?? 'active',
    };
    final error = PortfolioValidation.project(data);
    if (error != null) {
      notice(context, error);
      return;
    }
    setState(() => busy = true);
    try {
      final store = ref.read(storeProvider);
      String? id = widget.id;
      if (id == null) {
        final projects = await store.projects(uid);
        final used = projects.map((p) => p['id']).toSet();
        for (final op in store.queue.where(
          (o) =>
              o['uid'] == uid &&
              o['collection'] == 'projects' &&
              o['delete'] != true,
        )) {
          used.add(op['id']);
        }
        for (var slot = 0; slot < 20; slot++) {
          if (!used.contains('${uid}_$slot')) {
            id = '${uid}_$slot';
            break;
          }
        }
      }
      if (id == null) throw StateError('Máximo 20 proyectos');
      await store.put('projects', id, data);
      if (mounted) {
        notice(
          context,
          store.pending > 0 ? 'Pendiente de sincronizar' : 'Proyecto guardado',
        );
        context.go('/student/profile');
      }
    } catch (_) {
      if (mounted) notice(context, 'No se pudo guardar. Máximo 20 proyectos.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    String label,
    TextEditingController c, {
    int? max,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: TextField(
      controller: c,
      maxLength: max,
      maxLines: lines,
      decoration: InputDecoration(labelText: tr(ref, label)),
    ),
  );
  @override
  Widget build(BuildContext context) => AppShell(
    title: widget.id == null ? 'Nuevo proyecto' : 'Editar proyecto',
    child: LoadView<void>(
      future: loading,
      retry: () => setState(() { loading = load(); }),
      builder: (_) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          field('Título del proyecto', title, max: 80),
          field('Descripción', description, max: 500, lines: 5),
          DropdownButtonFormField<String>(
            initialValue: category,
            decoration: const InputDecoration(labelText: 'Categoría'),
            items: [
              'Académico',
              'Personal',
              'Laboral',
              'Investigación',
            ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
            onChanged: (v) => setState(() => category = v),
          ),
          const SizedBox(height: 18),
          field('Tecnologías separadas por comas', technologies),
          field('Enlace HTTPS (opcional)', url),
          if (category == 'Investigación')
            field('Enlace al artículo (opcional)', article),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Guardando…' : 'Publicar proyecto'),
          ),
        ],
      ),
    ),
  );
}
