import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/location_service.dart';
import '../data/place_search_service.dart';
import '../domain/internship.dart';
import 'location_help.dart';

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
  final controller = MapController(), query = TextEditingController();
  final search = PlaceSearchService();
  Place? selected;
  bool busy = false, searching = false, tilesFailed = false;
  String? error;
  bool gpsError = false;
  List<Place> results = [];
  @override
  void initState() {
    super.initState();
    selected = widget.initial;
  }

  @override
  void dispose() {
    controller.dispose();
    query.dispose();
    search.close();
    super.dispose();
  }

  void select(Place place) {
    setState(() {
      selected = place;
      results = [];
      error = null;
    });
    controller.move(LatLng(place.latitude, place.longitude), 15);
  }

  Future<void> locate() async {
    setState(() {
      gpsError = true;
      busy = true;
      error = null;
    });
    try {
      final p = await LocationService().current();
      if (mounted) select(p);
    } catch (e) {
      if (mounted) setState(() { error = e.toString(); });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> find() async {
    FocusScope.of(context).unfocus();
    setState(() {
      gpsError = false;
      searching = true;
      error = null;
    });
    try {
      final values = await search.search(query.text);
      if (mounted) {
        setState(() {
          results = values;
          if (values.isEmpty) error = 'No encontramos ese lugar. Prueba con distrito y ciudad, por ejemplo: San Sebastián, Cusco.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => error = e is StateError
              ? e.message.toString()
              : e is ArgumentError
              ? e.message.toString()
              : 'Sin respuesta del buscador. Comprueba internet o marca un punto manualmente.',
        );
      }
    } finally {
      if (mounted) setState(() => searching = false);
    }
  }

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Elige tu ubicación'),
        leading: IconButton(
          tooltip: 'Cancelar',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: query,
              textInputAction: TextInputAction.search,
              onSubmitted: searching ? null : (_) => find(),
              decoration: InputDecoration(
                labelText: 'Ciudad, distrito o dirección',
                hintText: 'Ej. Av. de la Cultura, Cusco',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Buscar dirección',
                  onPressed: searching ? null : find,
                  icon: searching
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward),
                ),
              ),
            ),
          ),
          if (results.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 180),
              child: ListView(
                shrinkWrap: true,
                children: results
                    .map(
                      (p) => ListTile(
                        leading: const Icon(Icons.location_on_outlined),
                        title: Text(
                          p.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => select(p),
                      ),
                    )
                    .toList(),
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 140),
                child: SingleChildScrollView(
                  child: LocationHelp(message: error!, showSettings: gpsError),
                ),
              ),
            ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: controller,
                  options: MapOptions(
                    initialCenter: selected == null
                        ? const LatLng(-13.5319, -71.9675)
                        : LatLng(selected!.latitude, selected!.longitude),
                    initialZoom: 13,
                    onTap: (_, p) => setState(() {
                      selected = Place(
                        p.latitude,
                        p.longitude,
                        'Punto seleccionado en el mapa',
                      );
                      results = [];
                    }),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'pe.unsaac.llankay',
                      errorTileCallback: (_, _, _) {
                        if (mounted && !tilesFailed) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) setState(() => tilesFailed = true);
                          });
                        }
                      },
                    ),
                    if (selected != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: LatLng(
                              selected!.latitude,
                              selected!.longitude,
                            ),
                            width: 48,
                            height: 48,
                            child: const Icon(
                              Icons.location_on,
                              size: 48,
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
                            Uri.parse(
                              'https://www.openstreetmap.org/copyright',
                            ),
                          ),
                          child: const Text(
                            '© OpenStreetMap contributors',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF801336),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Positioned(
                  top: 16,
                  right: 16,
                  child: FloatingActionButton.small(
                    heroTag: 'map-gps',
                    tooltip: 'Centrar en mi ubicación',
                    onPressed: busy ? null : locate,
                    child: busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.my_location),
                  ),
                ),
                if (tilesFailed)
                  const Positioned(
                    top: 12,
                    left: 12,
                    right: 80,
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: Text(
                          'No se cargó el mapa. Puedes buscar una dirección o reabrirlo cuando tengas internet.',
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    selected?.address ??
                        'Toca el mapa o busca un lugar para seleccionarlo.',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Búsqueda: Photon / datos OpenStreetMap. Solo se envía el texto que buscas.',
                    style: TextStyle(fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: selected == null || busy || searching
                        ? null
                        : () => Navigator.pop(context, selected),
                    icon: const Icon(Icons.check),
                    label: const Text('Confirmar ubicación'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
