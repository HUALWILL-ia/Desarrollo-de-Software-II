import '../../../core/utils/dates.dart';
import '../../../core/widgets/section_banner.dart';
import '../domain/offer_search.dart';
import 'location_help.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets/app_shell.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/providers.dart';
import '../data/internship_repository.dart';
import '../data/location_service.dart';
import '../domain/internship.dart';
import 'nearby_map.dart';
import 'place_picker.dart';

class InternshipsPage extends ConsumerStatefulWidget {
  const InternshipsPage({super.key});
  @override
  ConsumerState<InternshipsPage> createState() => _InternshipsPageState();
}

class _InternshipsPageState extends ConsumerState<InternshipsPage> {
  late Future<OffersResult> loading;
  Place? origin;
  final offerQuery = TextEditingController();
  String? selectedMode;
  @override
  void dispose() {
    offerQuery.dispose();
    super.dispose();
  }

  double radius = 10;
  bool remote = true, remember = false, locating = false;
  String? locationError;
  bool get employer =>
      ref.read(sessionProvider).asData?.value?.role == UserRole.company;
  @override
  void initState() {
    super.initState();
    origin = ref.read(internshipsProvider).savedOrigin();
    remember = origin != null;
    loading = load();
  }

  Future<OffersResult> load() => ref
      .read(internshipsProvider)
      .list(
        ownerId: employer ? ref.read(sessionProvider).asData?.value?.uid : null,
      );
  Future<void> setOrigin(Place point) async {
    if (remember) await ref.read(internshipsProvider).rememberOrigin(point);
    if (mounted) {
      setState(() {
        origin = point;
        locationError = null;
      });
    }
  }

  Future<void> locate() async {
    setState(() {
      locating = true;
      locationError = null;
    });
    try {
      await setOrigin(await LocationService().current());
    } catch (e) {
      if (mounted) {
        setState(
          () => locationError = e is LocationFailure
              ? e.message
              : e is StateError
              ? e.message.toString()
              : 'No se pudo obtener ubicación. Puedes elegir una zona en el mapa.',
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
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

  Future<void> changeStatus(Internship offer) async {
    final close = offer.status == 'open';
    if (!await confirm(
      context,
      close
          ? '¿Cerrar esta oferta de prácticas?'
          : '¿Reabrir esta oferta de prácticas?',
    )) {
      return;
    }
    try {
      await ref
          .read(internshipsProvider)
          .status(offer, close ? 'closed' : 'open');
      if (mounted) setState(() { loading = load(); });
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'No se pudo actualizar la oferta. Revisa conexión y permisos.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => AppShell(
    title: employer ? 'Mis ofertas de prácticas' : 'Prácticas cerca de mí',
    actions: [
      IconButton(
        tooltip: 'Actualizar ofertas',
        onPressed: () => setState(() { loading = load(); }),
        icon: const Icon(Icons.refresh),
      ),
    ],
    child: SingleChildScrollView(
      child: Column(
        children: [
          SectionBanner(
            eyebrow: employer
                ? 'Conecta con nuevos talentos'
                : 'Tu siguiente paso profesional',
            title: employer
                ? 'Publica una oportunidad'
                : 'Encuentra tu primera práctica',
            description: employer
                ? 'Comparte oportunidades con condiciones claras y una ubicación fácil de encontrar.'
                : 'Explora oportunidades cerca de tu zona. Puedes buscar una dirección sin compartir tu GPS.',
            icon: Icons.work_outline,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: TextField(
              controller: offerQuery,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Buscar por puesto, empresa o habilidad',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: offerQuery.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Limpiar búsqueda',
                        onPressed: () {
                          offerQuery.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final m in <String?>[null, ...Internship.modes])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(m ?? 'Todas'),
                        selected: selectedMode == m,
                        onSelected: (_) => setState(() => selectedMode = m),
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (employer)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => context.go('/company/location'),
                    icon: const Icon(Icons.business_outlined),
                    label: const Text('Ubicación de mi empresa'),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go('/company/internship/new'),
                    icon: const Icon(Icons.add),
                    label: const Text('Publicar prácticas'),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const Text(
                    'Tu ubicación se usa en este dispositivo y no se publica ni se envía a Firestore.',
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: locating ? null : locate,
                        icon: const Icon(Icons.my_location),
                        label: Text(
                          locating ? 'Buscando…' : 'Usar mi ubicación',
                        ),
                      ),
                      TextButton.icon(
                        onPressed: locating
                            ? null
                            : () async {
                                final point = await choosePlace(
                                  context,
                                  initial: origin,
                                );
                                if (point != null) await setOrigin(point);
                              },
                        icon: const Icon(Icons.map_outlined),
                        label: const Text('Elegir zona en mapa'),
                      ),
                    ],
                  ),
                  if (locationError != null)
                    LocationHelp(message: locationError!),
                  if (origin != null) ...[
                    Text(
                      origin!.address,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const Text(
                      'Zona seleccionada · distancias aproximadas en línea recta',
                    ),
                    Row(
                      children: [
                        const Text('Radio: '),
                        Expanded(
                          child: DropdownButton<double>(
                            value: radius,
                            isExpanded: true,
                            items: [5.0, 10.0, 25.0, 50.0, 100.0]
                                .map(
                                  (r) => DropdownMenuItem(
                                    value: r,
                                    child: Text('${r.round()} km'),
                                  ),
                                )
                                .toList(),
                            onChanged: (r) => setState(() => radius = r!),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Quitar ubicación guardada',
                          onPressed: () async {
                            await ref
                                .read(internshipsProvider)
                                .rememberOrigin(null);
                            if (mounted) {
                              setState(() {
                                origin = null;
                                remember = false;
                              });
                            }
                          },
                          icon: const Icon(Icons.location_off_outlined),
                        ),
                      ],
                    ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Recordar esta zona en este dispositivo',
                      ),
                      value: remember,
                      onChanged: (v) async {
                        await ref
                            .read(internshipsProvider)
                            .rememberOrigin(v == true ? origin : null);
                        if (mounted) setState(() => remember = v == true);
                      },
                    ),
                  ],
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Incluir prácticas remotas por separado'),
                    value: remote,
                    onChanged: (v) => setState(() => remote = v),
                  ),
                ],
              ),
            ),
          LoadView<OffersResult>(
            future: loading,
            retry: () => setState(() { loading = load(); }),
            builder: (result) {
              final filtered = result.offers
                  .where(
                    (o) =>
                        (selectedMode == null || o.mode == selectedMode) &&
                        matchesOfferText(
                          offerQuery.text,
                          o.company,
                          o.title,
                          o.description,
                        ),
                  )
                  .toList();
              final matches = employer
                  ? filtered.map((o) => NearbyInternship(o, null)).toList()
                  : nearbyInternships(
                      filtered,
                      origin,
                      radius,
                      includeRemote: remote,
                    );
              return ListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      '${matches.length} oportunidades${employer ? ' publicadas' : ' encontradas'}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (result.cached)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        'Sin conexión · hasta 100 ofertas guardadas${result.savedAt == null ? '' : ' · ${dateTime(result.savedAt!)}'}. Actualiza antes de contactar.',
                      ),
                    ),
                  if (!employer && origin == null)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 16),
                      child: Text(
                        'Elige tu zona para ver prácticas presenciales o híbridas cercanas. Las remotas no requieren ubicación.',
                      ),
                    ),
                  if (!employer && origin != null)
                    NearbyMap(
                      origin: origin!,
                      radius: radius,
                      matches: matches,
                    ),
                  if (matches.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        employer ? 'Aún no publicaste ofertas de prácticas.' : 'No encontramos prácticas con estos filtros. Prueba un radio mayor o actualiza las ofertas.',
                      ),
                    ),
                  for (final match in matches)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              match.offer.title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(match.offer.company),
                            Wrap(
                              spacing: 8,
                              children: [
                                Chip(label: Text(match.offer.mode)),
                                if (match.km != null)
                                  Chip(
                                    label: Text(
                                      'Aprox. ${match.km!.toStringAsFixed(1)} km',
                                    ),
                                  ),
                                if (employer)
                                  Chip(
                                    label: Text(
                                      match.offer.status == 'open'
                                          ? 'Abierta'
                                          : 'Cerrada',
                                    ),
                                  ),
                              ],
                            ),
                            if (match.offer.place != null)
                              Text(match.offer.place!.address),
                            Text(match.offer.description),
                            const SizedBox(height: 12),
                            if (employer)
                              Wrap(
                                spacing: 8,
                                children: [
                                  TextButton(
                                    onPressed: () => context.go(
                                      '/company/internship/${match.offer.id}/edit',
                                    ),
                                    child: const Text('Editar'),
                                  ),
                                  TextButton(
                                    onPressed: () => changeStatus(match.offer),
                                    child: Text(
                                      match.offer.status == 'open'
                                          ? 'Cerrar oferta'
                                          : 'Reabrir oferta',
                                    ),
                                  ),
                                ],
                              )
                            else
                              Wrap(
                                spacing: 8,
                                children: [
                                  if (match.offer.email.isNotEmpty)
                                    TextButton.icon(
                                      onPressed: () => open(
                                        Uri(
                                          scheme: 'mailto',
                                          path: match.offer.email,
                                          query:
                                              'subject=${Uri.encodeComponent('Prácticas en Llank’ay: ${match.offer.title}')}',
                                        ),
                                      ),
                                      icon: const Icon(Icons.mail_outline),
                                      label: const Text('Contactar empresa'),
                                    ),
                                  if (match.offer.url.isNotEmpty)
                                    TextButton(
                                      onPressed: () =>
                                          open(Uri.parse(match.offer.url)),
                                      child: const Text('Ver convocatoria'),
                                    ),
                                  if (match.offer.place != null)
                                    TextButton(
                                      onPressed: () => open(
                                        Uri.parse(
                                          'https://www.openstreetmap.org/?mlat=${match.offer.place!.latitude}&mlon=${match.offer.place!.longitude}#map=17/${match.offer.place!.latitude}/${match.offer.place!.longitude}',
                                        ),
                                      ),
                                      child: const Text('Ver ubicación'),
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
        ],
      ),
    ),
  );
}
