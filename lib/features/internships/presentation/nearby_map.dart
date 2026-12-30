import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/internship.dart';

/// Permite que las pruebas dibujen el mapa sin descargar teselas de internet.
final mapTilesEnabledProvider = Provider<bool>((_) => true);

/// Mapa con las prácticas que están dentro del radio elegido.
///
/// Recibe el resultado de [nearbyInternships], así que el mapa y la lista
/// siempre muestran lo mismo. Las remotas no tienen distancia y no se dibujan.
class NearbyMap extends StatelessWidget {
  const NearbyMap({
    super.key,
    required this.origin,
    required this.radius,
    required this.matches,
  });
  final Place origin;
  final double radius;
  final List<NearbyInternship> matches;

  @override
  Widget build(BuildContext context) {
    final points = groupByPlace(matches);
    final total = points.fold<int>(0, (sum, group) => sum + group.length);
    final km = radius.round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            total == 0
                ? 'Ninguna práctica a menos de $km km de tu zona'
                : total == 1
                ? '1 práctica a menos de $km km de tu zona'
                : '$total prácticas a menos de $km km de tu zona',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              height: 280,
              child: _MapView(
                origin: origin,
                radius: radius,
                points: points,
                // Dentro de la página, arrastrar con un dedo desplaza la lista.
                flags: InteractiveFlag.pinchZoom | InteractiveFlag.doubleTapZoom,
              ),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialogContext) => Dialog.fullscreen(
                  child: Scaffold(
                    appBar: AppBar(
                      title: const Text('Prácticas cerca de mí'),
                      leading: IconButton(
                        tooltip: 'Cerrar mapa',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ),
                    body: _MapView(
                      origin: origin,
                      radius: radius,
                      points: points,
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                ),
              ),
              icon: const Icon(Icons.fullscreen),
              label: const Text('Ampliar mapa'),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapView extends ConsumerStatefulWidget {
  const _MapView({
    required this.origin,
    required this.radius,
    required this.points,
    required this.flags,
  });
  final Place origin;
  final double radius;
  final List<List<NearbyInternship>> points;
  final int flags;
  @override
  ConsumerState<_MapView> createState() => _MapViewState();
}

class _MapViewState extends ConsumerState<_MapView> {
  bool tilesFailed = false;

  /// Rectángulo que contiene el círculo del radio (1° de latitud ≈ 111 km).
  LatLngBounds get bounds {
    final o = widget.origin;
    final lat = widget.radius / 111;
    final lng =
        lat / math.max(math.cos(o.latitude * math.pi / 180).abs(), 0.01);
    return LatLngBounds(
      LatLng(
        (o.latitude - lat).clamp(-85.0, 85.0).toDouble(),
        (o.longitude - lng).clamp(-180.0, 180.0).toDouble(),
      ),
      LatLng(
        (o.latitude + lat).clamp(-85.0, 85.0).toDouble(),
        (o.longitude + lng).clamp(-180.0, 180.0).toDouble(),
      ),
    );
  }

  void showOffers(List<NearbyInternship> group) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.6,
        ),
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final match in group)
              ListTile(
                leading: const Icon(Icons.work_outline),
                title: Text(match.offer.title),
                subtitle: Text(
                  '${match.offer.company} · ${match.offer.mode}\n'
                  'A ${match.km!.toStringAsFixed(1)} km en línea recta\n'
                  '${match.offer.place!.address}',
                ),
                isThreeLine: true,
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Text('El contacto y los requisitos están en la lista.'),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final origin = LatLng(widget.origin.latitude, widget.origin.longitude);
    return Stack(
      children: [
        FlutterMap(
          // Al cambiar de zona o de radio, el mapa se encuadra de nuevo.
          key: ValueKey(
            '${origin.latitude},${origin.longitude},${widget.radius}',
          ),
          options: MapOptions(
            initialCameraFit: CameraFit.bounds(
              bounds: bounds,
              padding: const EdgeInsets.all(16),
            ),
            interactionOptions: InteractionOptions(flags: widget.flags),
          ),
          children: [
            if (ref.watch(mapTilesEnabledProvider))
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'pe.edu.unsaac.llankay',
                errorTileCallback: (_, _, _) {
                  if (mounted && !tilesFailed) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => tilesFailed = true);
                    });
                  }
                },
              ),
            CircleLayer(
              circles: [
                CircleMarker(
                  point: origin,
                  radius: widget.radius * 1000,
                  useRadiusInMeter: true,
                  color: colors.primary.withValues(alpha: 0.10),
                  borderColor: colors.primary,
                  borderStrokeWidth: 2,
                ),
              ],
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: origin,
                  width: 22,
                  height: 22,
                  child: Semantics(
                    label: 'Tu zona',
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.blue.shade700,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                    ),
                  ),
                ),
                for (final group in widget.points)
                  Marker(
                    point: LatLng(
                      group.first.offer.place!.latitude,
                      group.first.offer.place!.longitude,
                    ),
                    width: 48,
                    height: 48,
                    // La punta del marcador queda sobre la dirección.
                    alignment: Alignment.topCenter,
                    child: Semantics(
                      button: true,
                      label: group.length == 1
                          ? 'Práctica: ${group.first.offer.title}'
                          : '${group.length} prácticas en esta dirección',
                      child: GestureDetector(
                        key: ValueKey('map-pin-${group.first.offer.id}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => showOffers(group),
                        child: Badge(
                          isLabelVisible: group.length > 1,
                          label: Text('${group.length}'),
                          child: const Icon(
                            Icons.location_on,
                            size: 48,
                            color: Color(0xFF801336),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.bottomRight,
              child: ColoredBox(
                color: Colors.white,
                child: InkWell(
                  onTap: () => launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 11, color: Color(0xFF801336)),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (tilesFailed)
          const Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(10),
                child: Text(
                  'No se cargó el fondo del mapa. Revisa tu conexión; la lista sigue disponible.',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
