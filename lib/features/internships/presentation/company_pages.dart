import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/app_shell.dart';
import '../../portfolio/presentation/providers.dart';
import '../data/internship_repository.dart';
import '../domain/internship.dart';
import 'place_picker.dart';

class CompanyLocationPage extends ConsumerStatefulWidget {
  const CompanyLocationPage({super.key});
  @override
  ConsumerState<CompanyLocationPage> createState() =>
      _CompanyLocationPageState();
}

class _CompanyLocationPageState extends ConsumerState<CompanyLocationPage> {
  final name = TextEditingController(), address = TextEditingController();
  Place? point;
  bool busy = false;
  late Future<void> loading;
  @override
  void initState() {
    super.initState();
    loading = load();
  }

  Future<void> load() async {
    final data = await ref.read(internshipsProvider).company();
    if (data != null) {
      name.text = data['name'] as String;
      point = Place.fromJson(Map<String, dynamic>.from(data['place'] as Map));
      address.text = point!.address;
    }
  }

  @override
  void dispose() {
    name.dispose();
    address.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (point == null) {
      notice(context, 'Selecciona un punto en el mapa.');
      return;
    }
    setState(() => busy = true);
    try {
      await ref
          .read(internshipsProvider)
          .saveCompany(
            name.text,
            Place(point!.latitude, point!.longitude, address.text),
          );
      if (mounted) {
        notice(context, 'Ubicación de la empresa guardada');
        context.go('/internships');
      }
    } catch (e) {
      if (mounted) {
        notice(
          context,
          e is ArgumentError
              ? e.message.toString()
              : 'No se pudo guardar. Revisa conexión y permisos.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppShell(
    title: 'Ubicación de mi empresa',
    child: LoadView<void>(
      future: loading,
      retry: () => setState(() { loading = load(); }),
      builder: (_) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Se usará como ubicación inicial para tus ofertas. La dirección de cada práctica publicada será visible para los estudiantes.',
          ),
          const SizedBox(height: 20),
          TextField(
            controller: name,
            maxLength: 100,
            decoration: const InputDecoration(
              labelText: 'Nombre de la empresa',
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: address,
            maxLength: 200,
            decoration: const InputDecoration(
              labelText: 'Dirección o referencia de la sede',
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: busy
                ? null
                : () async {
                    final p = await choosePlace(context, initial: point);
                    if (p != null && mounted) {
                      setState(() {
                        point = p;
                        if (address.text.trim().isEmpty) {
                          address.text = p.address;
                        }
                      });
                    }
                  },
            icon: const Icon(Icons.map_outlined),
            label: Text(
              point == null
                  ? 'Elegir sede en el mapa'
                  : 'Cambiar punto de la sede',
            ),
          ),
          if (point != null) const Text('Punto de la sede seleccionado'),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Guardando…' : 'Guardar ubicación'),
          ),
        ],
      ),
    ),
  );
}

class InternshipEditPage extends ConsumerStatefulWidget {
  const InternshipEditPage({super.key, this.id});
  final String? id;
  @override
  ConsumerState<InternshipEditPage> createState() => _InternshipEditPageState();
}

class _InternshipEditPageState extends ConsumerState<InternshipEditPage> {
  final company = TextEditingController(),
      title = TextEditingController(),
      description = TextEditingController(),
      address = TextEditingController(),
      email = TextEditingController(),
      url = TextEditingController();
  String mode = 'Presencial', status = 'open';
  String? id;
  Place? point;
  bool busy = false;
  late Future<void> loading;
  @override
  void initState() {
    super.initState();
    id = widget.id;
    loading = load();
  }

  Future<void> load() async {
    final repo = ref.read(internshipsProvider);
    if (widget.id != null) {
      final offer = await repo.get(widget.id!);
      if (offer == null || offer.ownerId != ref.read(uidProvider)) {
        throw StateError('Oferta no disponible');
      }
      company.text = offer.company;
      title.text = offer.title;
      description.text = offer.description;
      email.text = offer.email;
      url.text = offer.url;
      mode = offer.mode;
      status = offer.status;
      point = offer.place;
      address.text = point?.address ?? '';
    } else {
      final office = await repo.company();
      if (office != null) {
        company.text = office['name'] as String;
        point = Place.fromJson(
          Map<String, dynamic>.from(office['place'] as Map),
        );
        address.text = point!.address;
      }
    }
  }

  @override
  void dispose() {
    for (final c in [company, title, description, address, email, url]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> save() async {
    final repo = ref.read(internshipsProvider);
    final place = mode == 'Remota'
        ? null
        : point == null
        ? null
        : Place(point!.latitude, point!.longitude, address.text);
    final draft = Internship(
      id: id ?? '',
      ownerId: ref.read(uidProvider)!,
      company: company.text,
      title: title.text,
      description: description.text,
      mode: mode,
      status: status,
      email: email.text,
      url: url.text,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      place: place,
    );
    final error = draft.validate();
    if (error != null) {
      notice(context, error);
      return;
    }
    setState(() => busy = true);
    try {
      id ??= repo.newId();
      await repo.save(Internship.fromJson(id!, draft.toJson()));
      if (mounted) {
        notice(context, 'Oferta de prácticas guardada');
        context.go('/internships');
      }
    } catch (_) {
      if (mounted) {
        notice(context, 'No se pudo publicar. Revisa conexión y permisos.');
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget field(
    String label,
    TextEditingController c,
    int max, {
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextField(
      controller: c,
      maxLength: max,
      maxLines: lines,
      decoration: InputDecoration(
        labelText: label,
        helperText: max == 1500
            ? 'Incluye qu\u00e9 aprender\u00e1, requisitos y horario.'
            : null,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => AppShell(
    title: widget.id == null ? 'Publicar prácticas' : 'Editar oferta',
    child: LoadView<void>(
      future: loading,
      retry: () => setState(() { loading = load(); }),
      builder: (_) => ListView(
        padding: const EdgeInsets.all(24),
        children: [
          field('Empresa', company, 100),
          field('Título de la práctica', title, 100),
          field(
            'Descripción, requisitos y horario',
            description,
            1500,
            lines: 5,
          ),
          DropdownButtonFormField<String>(
            initialValue: mode,
            decoration: const InputDecoration(labelText: 'Modalidad'),
            items: Internship.modes
                .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                .toList(),
            onChanged: busy ? null : (m) => setState(() => mode = m!),
          ),
          const SizedBox(height: 16),
          if (mode != 'Remota') ...[
            field('Dirección de la práctica', address, 200),
            OutlinedButton.icon(
              onPressed: busy
                  ? null
                  : () async {
                      final p = await choosePlace(context, initial: point);
                      if (p != null && mounted) {
                        setState(() {
                          point = p;
                          if (address.text.trim().isEmpty) {
                            address.text = p.address;
                          }
                        });
                      }
                    },
              icon: const Icon(Icons.place_outlined),
              label: Text(
                point == null
                    ? 'Elegir ubicación en el mapa'
                    : 'Cambiar ubicación en el mapa',
              ),
            ),
            if (point != null)
              const Text(
                'Punto seleccionado. Puedes ajustarlo para esta oferta.',
              ),
            const SizedBox(height: 16),
          ],
          field('Correo de contacto', email, 200),
          field('Enlace de contacto HTTPS (opcional)', url, 500),
          const Text(
            'El nombre, contacto y ubicación de esta oferta serán visibles para quienes consulten prácticas.',
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(
              busy
                  ? 'Guardando…'
                  : status == 'open'
                  ? 'Publicar oferta'
                  : 'Guardar cambios (oferta cerrada)',
            ),
          ),
          const SizedBox(height: 72),
        ],
      ),
    ),
  );
}
