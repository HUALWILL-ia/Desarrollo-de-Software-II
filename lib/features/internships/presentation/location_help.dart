import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class LocationHelp extends StatelessWidget {
  const LocationHelp({
    super.key,
    required this.message,
    this.showSettings = true,
  });
  final String message;
  final bool showSettings;
  Future<void> open(BuildContext context, bool permission) async {
    try {
      final opened = permission
          ? await Geolocator.openAppSettings()
          : await Geolocator.openLocationSettings();
      if (opened) return;
    } catch (_) {}
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Abre los ajustes del dispositivo o navegador para cambiar los permisos de ubicación.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message),
        if (showSettings)
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: () => open(context, false),
                child: const Text('Activar GPS'),
              ),
              TextButton(
                onPressed: () => open(context, true),
                child: const Text('Revisar permisos'),
              ),
            ],
          ),
      ],
    ),
  );
}
