import '../../../core/widgets/app_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/app_shell.dart';
import '../../portfolio/domain/portfolio.dart';
import '../../portfolio/presentation/providers.dart';

class AdminPage extends ConsumerStatefulWidget {
  const AdminPage({super.key});
  @override
  ConsumerState<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends ConsumerState<AdminPage> {
  String collection = 'profiles', query = '';
  late Future<List<Record>> loading;
  @override
  void initState() {
    super.initState();
    loading = load();
  }

  Future<List<Record>> load() async {
    final db = ref.read(dbProvider);
    if (db == null) throw StateError('Firebase no configurado');
    final result = await db.collection(collection).limit(200).get();
    return result.docs
        .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
        .toList();
  }

  Future<void> moderate(Record item, String action) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: AppText('$action contenido'),
        content: TextField(
          controller: controller,
          maxLength: 300,
          decoration: const InputDecoration(labelText: 'Motivo obligatorio'),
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
            child: const AppText('Confirmar'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null) return;
    try {
      final db = ref.read(dbProvider)!, uid = ref.read(uidProvider)!;
      final target = db.collection(collection).doc(item['id'] as String),
          log = db.collection('admin_logs').doc();
      final batch = db.batch();
      final now = DateTime.now().millisecondsSinceEpoch;
      batch.update(target, {
        if (collection == 'reports')
          'resolved': true
        else
          'status': action == 'Reactivar'
              ? 'active'
              : action == 'Ocultar'
              ? 'hidden'
              : 'suspended',
        'moderationReason': reason,
        'latestLogId': log.id,
        'updatedAt': now,
      });
      batch.set(log, {
        'adminId': uid,
        'collection': collection,
        'targetId': item['id'],
        'action': action,
        'reason': reason,
        'createdAt': now,
      });
      await batch.commit();
      if (mounted) {
        notice(context, 'Acción registrada');
        setState(() { loading = load(); });
      }
    } catch (_) {
      if (mounted) {
        notice(context, 'No se pudo moderar. Comprueba conexión y permisos.');
      }
    }
  }

  @override
  Widget build(BuildContext context) => AppShell(
    title: 'Moderación',
    child: Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(20),
          child: Text(
            'Todo bajo control',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'profiles', label: AppText('Perfiles')),
            ButtonSegment(value: 'projects', label: AppText('Proyectos')),
            ButtonSegment(value: 'reports', label: AppText('Reportes')),
          ],
          selected: {collection},
          onSelectionChanged: (s) => setState(() {
            collection = s.first;
            loading = load();
          }),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            decoration: const InputDecoration(
              labelText: 'Buscar por nombre o correo',
            ),
            onChanged: (v) => setState(() { query = v.toLowerCase(); }),
          ),
        ),
        Expanded(
          child: LoadView<List<Record>>(
            future: loading,
            retry: () => setState(() { loading = load(); }),
            builder: (items) {
              final values = items
                  .where(
                    (p) =>
                        '${p['name'] ?? p['title'] ?? p['reason']} ${p['email'] ?? ''}'
                            .toLowerCase()
                            .contains(query),
                  )
                  .toList();
              return ListView(
                children: [
                  if (collection == 'reports')
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        'Reportes pendientes: ${items.where((p) => p['resolved'] != true).length}',
                      ),
                    ),
                  if (values.isEmpty)
                    const ListTile(title: AppText('No hay contenidos')),
                  for (final p in values)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${p['name'] ?? p['title'] ?? p['reason']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '${p['status'] ?? (p['resolved'] == true ? 'Resuelto' : 'Pendiente')}',
                            ),
                            Wrap(
                              children: [
                                if (collection == 'reports')
                                  TextButton(
                                    onPressed: p['resolved'] == true
                                        ? null
                                        : () => moderate(p, 'Resolver'),
                                    child: const AppText(
                                      'Marcar como resuelto',
                                    ),
                                  )
                                else
                                  for (final action in [
                                    'Ocultar',
                                    'Suspender',
                                    'Reactivar',
                                  ])
                                    TextButton(
                                      onPressed: () => moderate(p, action),
                                      child: Text(action),
                                    ),
                              ],
                            ),
                          ],
                        ),
                      ),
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
