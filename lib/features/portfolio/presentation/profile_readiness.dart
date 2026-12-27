import 'package:flutter/material.dart';

class ProfileReadiness extends StatelessWidget {
  const ProfileReadiness({
    super.key,
    required this.profile,
    required this.projectCount,
  });
  final Map<String, dynamic> profile;
  final int projectCount;
  @override
  Widget build(BuildContext context) {
    final checks = <String, bool>{
      'Completa tu nombre': (profile['name'] as String? ?? '')
          .trim()
          .isNotEmpty,
      'Añade un título profesional': (profile['title'] as String? ?? '')
          .trim()
          .isNotEmpty,
      'Cuéntanos sobre ti':
          (profile['summary'] as String? ?? '').trim().length >= 20,
      'Incluye tus tecnologías':
          (profile['technologies'] as List? ?? []).isNotEmpty,
      'Personaliza tu foto': (profile['photo'] as String? ?? '').isNotEmpty,
      'Comparte tu GitHub (opcional)':
          (profile['github'] as String? ?? '').isNotEmpty,
      'Añade un proyecto': projectCount > 0,
    };
    final complete = checks.values.where((v) => v).length,
        missing = checks.entries
            .where((e) => !e.value)
            .take(3)
            .map((e) => e.key);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.insights,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Haz destacar tu portafolio',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text('${(100 * complete / checks.length).round()}%'),
              ],
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: complete / checks.length,
              borderRadius: BorderRadius.circular(8),
              minHeight: 6,
            ),
            const SizedBox(height: 12),
            Text(
              complete == checks.length
                  ? 'Tu presentación está completa. Mantén tus proyectos al día.'
                  : missing.join(' · '),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sugerencias para presentar tu talento, no requisitos obligatorios.',
              style: TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}
