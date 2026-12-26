import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(28),
            children: [
              const Row(
                children: [
                  CircleAvatar(child: Text('LL')),
                  SizedBox(width: 12),
                  Text(
                    'Llank’ay',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 56),
              const Text(
                'TU TALENTO, VISIBLE',
                style: TextStyle(
                  letterSpacing: 2,
                  fontSize: 11,
                  color: AppTheme.wine,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Bienvenido de nuevo',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              const Text(
                'Conecta tu trabajo académico con nuevas oportunidades.',
              ),
              const SizedBox(height: 28),
              const Text(
                'Fundamentos en desarrollo',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'El acceso y registro estarán disponibles después de configurar Firebase y el servicio seguro de roles. No se enviaron datos ni se creó una sesión.',
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => showAboutDialog(
                  context: context,
                  applicationName: 'Llank’ay',
                  applicationVersion: '0.1.0 • Fundamentos',
                  children: [
                    const Text('UNSAAC · Talento universitario en Cusco'),
                  ],
                ),
                child: const Text('Acerca de Llank’ay'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
