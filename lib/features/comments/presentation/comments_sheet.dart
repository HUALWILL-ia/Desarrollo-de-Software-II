import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets/profile_avatar.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/providers.dart';
import '../domain/comment.dart';
import 'providers.dart';

/// Abre los comentarios de un proyecto en una hoja inferior.
Future<void> showComments(
  BuildContext context, {
  required String projectId,
  required String projectOwnerId,
  required String projectTitle,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => FractionallySizedBox(
    heightFactor: 0.85,
    child: CommentsSheet(
      projectId: projectId,
      projectOwnerId: projectOwnerId,
      projectTitle: projectTitle,
    ),
  ),
);

/// Botón «Comentarios (n)» de cada proyecto. El número se consulta una vez y
/// se actualiza al cerrar la hoja.
class CommentsButton extends ConsumerStatefulWidget {
  const CommentsButton({
    super.key,
    required this.projectId,
    required this.projectOwnerId,
    required this.projectTitle,
  });
  final String projectId, projectOwnerId, projectTitle;

  @override
  ConsumerState<CommentsButton> createState() => _CommentsButtonState();
}

class _CommentsButtonState extends ConsumerState<CommentsButton> {
  Future<int>? _count;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  // Cuerpo con llaves: con «=>» devolvería el Future y setState lo rechaza.
  void _refresh() {
    _count = ref.read(commentsProvider)?.count(widget.projectId);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<int>(
    future: _count,
    builder: (context, snapshot) {
      final n = snapshot.data;
      return TextButton.icon(
        onPressed: () async {
          await showComments(
            context,
            projectId: widget.projectId,
            projectOwnerId: widget.projectOwnerId,
            projectTitle: widget.projectTitle,
          );
          if (mounted) setState(_refresh);
        },
        icon: const Icon(Icons.forum_outlined),
        label: Text(n == null || n == 0 ? 'Comentarios' : 'Comentarios ($n)'),
      );
    },
  );
}

/// Lista en tiempo real y caja para escribir.
///
/// - Estudiantes y empresas verificados pueden comentar (también el dueño,
///   para responder).
/// - El autor edita o borra su comentario; el dueño del proyecto puede borrar
///   cualquier comentario de su proyecto.
/// - Las mismas reglas están en `firestore.rules` (`match /comments`).
class CommentsSheet extends ConsumerStatefulWidget {
  const CommentsSheet({
    super.key,
    required this.projectId,
    required this.projectOwnerId,
    required this.projectTitle,
  });
  final String projectId, projectOwnerId, projectTitle;

  @override
  ConsumerState<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<CommentsSheet> {
  final _text = TextEditingController();
  final _form = GlobalKey<FormState>();
  Stream<List<Comment>>? _stream;
  bool _sending = false;
  String? _editing; // id del comentario que se está editando

  @override
  void initState() {
    super.initState();
    _stream = ref.read(commentsProvider)?.watch(widget.projectId);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _say(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _send(Session session) async {
    final source = ref.read(commentsProvider);
    if (source == null || !_form.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      if (_editing != null) {
        await source.edit(_editing!, _text.text);
      } else {
        final name = ref.read(authorNameProvider);
        await source.add(
          projectId: widget.projectId,
          projectOwnerId: widget.projectOwnerId,
          authorId: session.uid,
          authorName: name.isEmpty ? 'Usuario de Llank’ay' : name,
          authorRole: session.role.name,
          text: _text.text,
        );
      }
      _text.clear();
      if (mounted) setState(() => _editing = null);
    } catch (_) {
      if (mounted) _say('Necesitas conexión para esta acción');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(Comment comment) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar este comentario?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(commentsProvider)!.delete(comment.id);
      if (mounted) _say('Comentario eliminado');
    } catch (_) {
      if (mounted) _say('No se pudo eliminar. Revisa tu conexión.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider).asData?.value;
    final theme = Theme.of(context);
    final canWrite =
        session != null &&
        session.verified &&
        session.role != UserRole.admin &&
        _stream != null;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Comentarios', style: theme.textTheme.titleLarge),
                Text(
                  widget.projectTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _stream == null
                ? const Center(
                    child: Text('Los comentarios necesitan Firebase.'),
                  )
                : StreamBuilder<List<Comment>>(
                    stream: _stream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        // Un stream de Firestore con error no se recupera
                        // solo (p. ej. índice aún en construcción): se crea
                        // uno nuevo.
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'No se pudieron cargar los comentarios',
                              ),
                              TextButton(
                                onPressed: () => setState(() {
                                  _stream = ref
                                      .read(commentsProvider)
                                      ?.watch(widget.projectId);
                                }),
                                child: const Text('Reintentar'),
                              ),
                            ],
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final items = snapshot.data!;
                      if (items.isEmpty) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Aún no hay comentarios. Sé el primero en '
                              'opinar sobre este proyecto.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) =>
                            _tile(items[i], session, theme),
                      );
                    },
                  ),
          ),
          if (canWrite)
            SafeArea(
              top: false,
              child: Form(
                key: _form,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _text,
                          enabled: !_sending,
                          minLines: 1,
                          maxLines: 4,
                          maxLength: CommentValidation.maxLength,
                          textCapitalization: TextCapitalization.sentences,
                          validator: CommentValidation.text,
                          decoration: InputDecoration(
                            hintText: 'Escribe un comentario',
                            labelText: _editing == null
                                ? null
                                : 'Editando tu comentario',
                          ),
                        ),
                      ),
                      if (_editing != null)
                        IconButton(
                          tooltip: 'Cancelar edición',
                          onPressed: () => setState(() {
                            _editing = null;
                            _text.clear();
                          }),
                          icon: const Icon(Icons.close),
                        ),
                      IconButton.filled(
                        tooltip: 'Publicar',
                        onPressed: _sending ? null : () => _send(session),
                        icon: _sending
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tile(Comment c, Session? session, ThemeData theme) {
    final mine = session?.uid == c.authorId;
    final ownsProject = session?.uid == widget.projectOwnerId;
    return ListTile(
      leading: ProfileAvatar(name: c.authorName, size: 40),
      title: Wrap(
        spacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(c.authorName, style: const TextStyle(fontWeight: FontWeight.w600)),
          if (c.authorId == widget.projectOwnerId)
            _badge('Autor', theme)
          else if (c.roleLabel.isNotEmpty)
            _badge(c.roleLabel, theme),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 4),
          Text(c.text, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 4),
          Text(
            '${commentDate(c.createdAt)}${c.edited ? ' · editado' : ''}',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
      trailing: mine || ownsProject
          ? PopupMenuButton<String>(
              tooltip: 'Opciones',
              onSelected: (action) {
                if (action == 'edit') {
                  setState(() {
                    _editing = c.id;
                    _text.text = c.text;
                  });
                } else {
                  _delete(c);
                }
              },
              itemBuilder: (_) => [
                if (mine)
                  const PopupMenuItem(value: 'edit', child: Text('Editar')),
                const PopupMenuItem(value: 'delete', child: Text('Eliminar')),
              ],
            )
          : null,
    );
  }

  Widget _badge(String label, ThemeData theme) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: theme.colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      style: theme.textTheme.labelSmall?.copyWith(
        color: theme.colorScheme.onSecondaryContainer,
      ),
    ),
  );
}
