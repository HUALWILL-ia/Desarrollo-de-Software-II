import '../../../core/widgets/app_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_shell.dart';
import '../domain/portfolio.dart';
import 'providers.dart';

class ProfileEditPage extends ConsumerStatefulWidget {
  const ProfileEditPage({super.key});
  @override
  ConsumerState<ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends ConsumerState<ProfileEditPage> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      title = TextEditingController(),
      summary = TextEditingController(),
      technologies = TextEditingController(),
      github = TextEditingController(),
      email = TextEditingController(),
      phone = TextEditingController();
  String level = 'Pregrado';
  bool shareEmail = false, sharePhone = false, available = true, busy = false;
  Record original = {};
  late Future<void> loading;
  @override
  void initState() {
    super.initState();
    loading = load();
  }

  Future<void> load() async {
    final store = ref.read(storeProvider), uid = ref.read(uidProvider);
    if (uid == null) return;
    original = await store.get('profiles', uid) ?? {};
    final contact = await store.get('profiles/$uid/private', 'contact') ?? {};
    name.text = original['name'] as String? ?? '';
    title.text = original['title'] as String? ?? '';
    summary.text = original['summary'] as String? ?? '';
    technologies.text = List<String>.from(original['technologies'] ?? [])
        .join(', ');
    github.text = original['github'] as String? ?? '';
    email.text = contact['email'] as String? ?? '';
    phone.text = contact['phone'] as String? ?? '';
    level = original['level'] as String? ?? 'Pregrado';
    shareEmail = original['shareEmail'] == true;
    sharePhone = original['sharePhone'] == true;
    available = original['available'] != false;
  }

  @override
  void dispose() {
    for (final c in [
      name,
      title,
      summary,
      technologies,
      github,
      email,
      phone,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final data = <String, dynamic>{
      'name': name.text.trim(),
      'title': title.text.trim(),
      'summary': summary.text.trim(),
      'level': level,
      'technologies': tags(technologies.text),
      'github': github.text.trim(),
      'shareEmail': shareEmail,
      'sharePhone': sharePhone,
      'email': shareEmail ? email.text.trim() : '',
      'phone': sharePhone ? phone.text.trim() : '',
      'available': available,
      'photo': original['photo'] ?? '',
      'status': original['status'] ?? 'active',
    };
    final error = PortfolioValidation.profile(data);
    if (error != null) {
      notice(context, error);
      return;
    }
    setState(() => busy = true);
    try {
      final store = ref.read(storeProvider), uid = ref.read(uidProvider)!;
      await store.put('profiles/$uid/private', 'contact', {
        'email': email.text.trim(),
        'phone': phone.text.trim(),
      });
      await store.put('profiles', uid, data);
      if (mounted) {
        notice(
          context,
          store.pending > 0 ? 'Pendiente de sincronizar' : 'Perfil guardado',
        );
        context.go('/student/profile');
      }
    } catch (_) {
      if (mounted) notice(context, 'No se pudo guardar el perfil');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    String label,
    TextEditingController controller, {
    int? max,
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: TextFormField(
      controller: controller,
      maxLength: max,
      maxLines: lines,
      decoration: InputDecoration(labelText: tr(ref, label)),
    ),
  );
  @override
  Widget build(BuildContext context) => AppShell(
    title: 'Editar perfil',
    actions: [
      TextButton(
        onPressed: busy ? null : save,
        child: const AppText('Guardar', style: TextStyle(color: Colors.white)),
      ),
    ],
    child: LoadView<void>(
      future: loading,
      retry: () => setState(() { loading = load(); }),
      builder: (_) => Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            field('Nombre completo', name, max: 100),
            field('Título profesional', title, max: 100),
            field('Resumen', summary, max: 300, lines: 4),
            field('Tecnologías separadas por comas (máx. 15)', technologies),
            DropdownButtonFormField<String>(
              initialValue: level,
              decoration: const InputDecoration(labelText: 'Nivel académico'),
              items: [
                'Pregrado',
                'Posgrado',
              ].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
              onChanged: (s) => level = s!,
            ),
            const SizedBox(height: 18),
            field('GitHub (opcional)', github),
            field('Correo privado', email),
            field('Teléfono privado', phone),
            SwitchListTile(
              title: const AppText('Mostrar correo a empresas'),
              value: shareEmail,
              onChanged: (v) => setState(() => shareEmail = v),
            ),
            SwitchListTile(
              title: const AppText('Mostrar teléfono a empresas'),
              value: sharePhone,
              onChanged: (v) => setState(() => sharePhone = v),
            ),
            SwitchListTile(
              title: const AppText('Disponible para oportunidades'),
              value: available,
              onChanged: (v) => setState(() => available = v),
            ),
            FilledButton(
              onPressed: busy ? null : save,
              child: Text(busy ? 'Guardando…' : 'Guardar perfil'),
            ),
          ],
        ),
      ),
    ),
  );
}
