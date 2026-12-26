import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/location_service.dart';
import '../domain/internship.dart';

Future<Place?> choosePlace(BuildContext context, {Place? initial}) =>
    showDialog<Place>(
      context: context,
      builder: (_) => _MapDialog(initial: initial),
    );

class _MapDialog extends StatefulWidget {
  const _MapDialog({this.initial});
  final Place? initial;
  @override
  State<_MapDialog> createState() => _MapDialogState();
}

class _MapDialogState extends State<_MapDialog> {
  final controller = MapController();
  LatLng? point;
  bool locating = false;
  String? error;
  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      point = LatLng(widget.initial!.latitude, widget.initial!.longitude);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> locate() async {
    setState(() {
      locating = true;
      error = null;
    });
    try {
      final place = await LocationService().current();
      if (!mounted) return;
      setState(() => point = LatLng(place.latitude, place.longitude));
      controller.move(point!, 15);
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is StateError
              ? e.message.toString()
              : 'No se pudo obtener tu ubicación. Marca un punto en el mapa.',
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Seleccionar ubicación'),
    content: SizedBox(
      width: 600,
      height: 420,
      child: Column(
        children: [
          const Text(
            'Toca el mapa para elegir un punto. El mapa usa OpenStreetMap.',
          ),
          Expanded(
            child: FlutterMap(
              mapController: controller,
              options: MapOptions(
                initialCenter: point ?? const LatLng(-13.5319, -71.9675),
                initialZoom: 13,
                onTap: (_, p) => setState(() => point = p),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'pe.unsaac.llankay',
                ),
                if (point != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: point!,
                        width: 42,
                        height: 42,
                        child: const Icon(
                          Icons.location_on,
                          size: 42,
                          color: Color(0xFF801336),
                        ),
                      ),
                    ],
                  ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: ColoredBox(
                    color: Colors.white,
                    child: TextButton(
                      onPressed: () => launchUrl(
                        Uri.parse('https://www.openstreetmap.org/copyright'),
                      ),
                      child: const Text(
                        '© OpenStreetMap contributors',
                        style: TextStyle(fontSize: 11),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            onPressed: locating ? null : locate,
            icon: const Icon(Icons.my_location),
            label: Text(
              locating
                  ? 'Buscando ubicación…'
                  : 'Usar ubicación del dispositivo',
            ),
          ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: point == null || locating
            ? null
            : () => Navigator.pop(
                context,
                Place(
                  point!.latitude,
                  point!.longitude,
                  widget.initial?.address ?? 'Punto elegido en el mapa',
                ),
              ),
        child: const Text('Usar este punto'),
      ),
    ],
  );
}
