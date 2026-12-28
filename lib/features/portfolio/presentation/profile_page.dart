import '../../../core/widgets/profile_avatar.dart';
import 'profile_readiness.dart';
import '../../../core/widgets/app_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/photo.dart';

import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/app_shell.dart';
import '../../comments/presentation/comments_sheet.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/providers.dart';
import '../domain/portfolio.dart';
import '../domain/contact.dart';
import 'providers.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key, this.id});
  final String? id;
  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  late Future<(Record?, List<Record>)> loading;
  double? progress;
  String get uid => widget.id ?? ref.read(uidProvider)!;
  bool get own => uid == ref.read(uidProvider);
  @override
  void initState() {
    super.initState();
    loading = load();
  }

  Future<(Record?, List<Record>)> load() async {
    final store = ref.read(storeProvider);
    return (await store.get('profiles', uid), await store.projects(uid));
  }

  Future<void> photo(Record profile, ImageSource source) async {
    final store = ref.read(storeProvider);
    if (store.offline || ref.read(dbProvider) == null) {
      notice(context, 'Necesitas conexión para esta acción');
      return;
    }
    try {
      if (source == ImageSource.camera && !kIsWeb) {
        final granted = await Permission.camera.request();
        if (!granted.isGranted) {
          if (mounted) {
            notice(
              context,
              'Necesitamos acceso a la c\u00e1mara. Puedes elegir de la galer\u00eda.',
            );
          }
          return;
        }
      }
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 90,
      );
      if (file == null) return;
      final bytes = squarePhoto(await file.readAsBytes());
      if (!mounted) return;
      final approved = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const AppText('Vista previa'),
          content: Image.memory(
            bytes,
            width: 220,
            height: 220,
            fit: BoxFit.cover,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const AppText('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const AppText('Usar foto'),
            ),
          ],
        ),
      );
      if (approved != true) return;
      // Sin Storage: la foto viaja dentro del perfil (ver domain/photo.dart).
      // La barra avanza por etapas: reducir, guardar y confirmar.
      setState(() => progress = 0.2);
      final avatar = avatarDataUri(avatarPhoto(bytes));
      if (mounted) setState(() => progress = 0.6);
      await store.put('profiles', uid, {
        ...profile..remove('id'),
        'photo': avatar,
      });
      if (mounted) setState(() => progress = 1);
      if (mounted) setState(() { loading = load(); });
    } on PlatformException catch (e) {
      // image_picker avisa así cuando el sistema niega la cámara o la galería.
      debugPrint('Foto de perfil (plataforma): ${e.code} ${e.message}');
      if (mounted) {
        notice(
          context,
          e.code.contains('access_denied')
              ? 'Necesitamos acceso a la cámara. Puedes elegir de la galería.'
              : 'No se pudo abrir la cámara o la galería.',
        );
      }
    } catch (e, stack) {
      // Cualquier otro fallo (imagen, guardado) se registra para depurarlo y
      // no se confunde con un problema de permisos.
      debugPrint('Foto de perfil: $e\n$stack');
      if (mounted) notice(context, 'No se pudo guardar la foto');
    } finally {
      if (mounted) setState(() => progress = null);
    }
  }

  Future<void> contact(Record p) async {
    final uris = contactUris(p);
    final email =
        uris.where((u) => u.scheme == 'mailto').firstOrNull?.path ?? '';
    final phone = uris.where((u) => u.scheme == 'tel').firstOrNull?.path ?? '';
    if (email.isEmpty && phone.isEmpty) {
      notice(context, 'Este estudiante no comparte datos de contacto');
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (email.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.mail_outline),
                title: Text(email),
                onTap: () => open(
                  Uri(
                    scheme: 'mailto',
                    path: email,
                    query:
                        'subject=${Uri.encodeComponent('Interés en tu perfil en Llank’ay')}',
                  ),
                ),
              ),
            if (phone.isNotEmpty)
              ListTile(
                leading: const Icon(Icons.phone),
                title: Text(phone),
                onTap: () => open(Uri(scheme: 'tel', path: phone)),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> open(Uri uri) async {
    try {
      if (!await launchUrl(uri)) throw StateError('No app');
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'No hay una aplicación disponible para abrir el enlace',
        );
      }
    }
  }

  Future<void> report() async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const AppText('Reportar perfil'),
        content: TextField(
          controller: controller,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Motivo'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const AppText('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                Navigator.pop(context, controller.text.trim());
              }
            },
            child: const AppText('Enviar reporte'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null) return;
    try {
      final db = ref.read(dbProvider)!;
      await db.collection('reports').add({
        'reporterId': ref.read(uidProvider),
        'targetId': uid,
        'reason': reason,
        'resolved': false,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      });
      if (mounted) notice(context, 'Reporte registrado');
    } catch (_) {
      if (mounted) notice(context, 'Necesitas conexión para enviar el reporte');
    }
  }

  Future<void> favorite() async {
    final store = ref.read(storeProvider), owner = ref.read(uidProvider)!;
    final values = List<String>.from(store.cached('favorites')?['ids'] ?? []);
    final removing = values.contains(uid);
    if (removing) {
      values.remove(uid);
    } else {
      values.insert(0, uid);
    }
    await store.cache('favorites', {'ids': values});
    await store.put('favorites', '${owner}_$uid', {
      'ownerId': owner,
      'profileId': uid,
      'savedAt': DateTime.now().millisecondsSinceEpoch,
    }, delete: removing);
    if (mounted) {
      notice(context, removing ? 'Perfil quitado' : 'Perfil guardado');
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => AppShell(
    title: own ? 'Mi portafolio' : 'Perfil',
    child: LoadView<(Record?, List<Record>)>(
      future: loading,
      retry: () => setState(() { loading = load(); }),
      builder: (result) {
        final p = result.$1;
        if (p == null) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppText('Aún no hay un portafolio'),
                if (own)
                  FilledButton(
                    onPressed: () => context.go('/student/profile/edit'),
                    child: const AppText('Crear portafolio'),
                  ),
              ],
            ),
          );
        }
        if (p['status'] != 'active' && !own) {
          return const Center(child: AppText('Perfil no disponible'));
        }
        final role = ref.watch(sessionProvider).asData?.value?.role;
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (p['status'] != 'active')
              const AppText('Tu perfil está suspendido u oculto'),
            Center(
              child: ProfileAvatar(
                name: p['name'] as String? ?? '',
                url: p['photo'] as String? ?? '',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              p['name'] as String? ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            Text(p['title'] as String? ?? '', textAlign: TextAlign.center),
            AppText('UNSAAC · ${p['level']}', textAlign: TextAlign.center),
            if (p['available'] == true)
              const Center(
                child: Chip(label: AppText('Disponible para prácticas')),
              ),
            if (own)
              ProfileReadiness(profile: p, projectCount: result.$2.length),
            if (own) ...[
              TextButton(
                onPressed: () => context.go('/student/profile/edit'),
                child: const AppText('Editar perfil'),
              ),
              Wrap(
                spacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: progress != null
                        ? null
                        : () => photo(p, ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined),
                    label: const AppText('Tomar foto'),
                  ),
                  TextButton.icon(
                    onPressed: progress != null
                        ? null
                        : () => photo(p, ImageSource.gallery),
                    icon: const Icon(Icons.image_outlined),
                    label: const AppText('Elegir de la galería'),
                  ),
                ],
              ),
              if (progress != null) LinearProgressIndicator(value: progress),
            ] else ...[
              FilledButton.icon(
                onPressed: () => contact(p),
                icon: const Icon(Icons.mail_outline),
                label: const AppText('Contactar'),
              ),
              if (role == UserRole.company)
                OutlinedButton.icon(
                  onPressed: favorite,
                  icon: const Icon(Icons.bookmark_outline),
                  label: Text(
                    List<String>.from(
                          ref.read(storeProvider).cached('favorites')?['ids'] ??
                              [],
                        ).contains(uid)
                        ? 'Guardado'
                        : 'Guardar',
                  ),
                ),
              TextButton(
                onPressed: report,
                child: const AppText('Reportar perfil'),
              ),
            ],
            const SizedBox(height: 20),
            const AppText('Sobre mí', style: TextStyle(fontSize: 20)),
            Text(p['summary'] as String? ?? ''),
            const SizedBox(height: 20),
            const AppText('Tecnologías', style: TextStyle(fontSize: 20)),
            Wrap(
              spacing: 8,
              children: List<String>.from(p['technologies'] ?? [])
                  .map((s) => Chip(label: Text(s)))
                  .toList(),
            ),
            if ((p['github'] as String? ?? '').isNotEmpty)
              TextButton(
                onPressed: () => open(Uri.parse(p['github'] as String)),
                child: const AppText('Ver GitHub'),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const AppText('Proyectos', style: TextStyle(fontSize: 20)),
                if (own)
                  TextButton.icon(
                    onPressed: () => context.go('/student/project/new'),
                    icon: const Icon(Icons.add),
                    label: const AppText('Añadir'),
                  ),
              ],
            ),
            if (result.$2.isEmpty) const AppText('Aún no hay proyectos'),
            for (final project in result.$2)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        project['title'] as String? ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (project['category'] == 'Investigación')
                        const Chip(label: AppText('Investigación')),
                      Text(project['description'] as String? ?? ''),
                      Wrap(
                        spacing: 8,
                        children: List<String>.from(
                          project['technologies'] ?? [],
                        ).map((s) => Chip(label: Text(s))).toList(),
                      ),
                      // Fase 4: comentarios de estudiantes y empresas.
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => showComments(
                            context,
                            projectId: project['id'] as String,
                            projectOwnerId:
                                project['ownerId'] as String? ?? uid,
                            projectTitle: project['title'] as String? ?? '',
                          ),
                          icon: const Icon(Icons.forum_outlined),
                          label: const Text('Comentarios'),
                        ),
                      ),
                      for (final field in ['url', 'article'])
                        if ((project[field] as String? ?? '').isNotEmpty)
                          TextButton(
                            onPressed: () =>
                                open(Uri.parse(project[field] as String)),
                            child: Text(
                              field == 'article'
                                  ? 'Ver artículo'
                                  : 'Abrir proyecto',
                            ),
                          ),
                      if (own)
                        Row(
                          children: [
                            TextButton(
                              onPressed: () => context.go(
                                '/student/project/${project['id']}/edit',
                              ),
                              child: const AppText('Editar'),
                            ),
                            TextButton(
                              onPressed: () async {
                                if (await confirm(
                                  context,
                                  '¿Eliminar este proyecto?',
                                )) {
                                  try {
                                    await ref
                                        .read(storeProvider)
                                        .put(
                                          'projects',
                                          project['id'] as String,
                                          {},
                                          delete: true,
                                        );
                                    if (mounted) {
                                      setState(() { loading = load(); });
                                    }
                                  } catch (_) {
                                    if (context.mounted) {
                                      notice(context, 'No se pudo eliminar');
                                    }
                                  }
                                }
                              },
                              child: const AppText('Eliminar'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            if (p['updatedAt'] is int)
              Text(
                'Última actualización: ${DateTime.fromMillisecondsSinceEpoch(p['updatedAt'] as int)}',
                style: const TextStyle(fontSize: 12),
              ),
          ],
        );
      },
    ),
  );
}
