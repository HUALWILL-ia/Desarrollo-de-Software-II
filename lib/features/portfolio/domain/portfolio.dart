typedef Record = Map<String, dynamic>;
List<String> tags(String text) => text
    .split(',')
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toSet()
    .toList();

abstract final class PortfolioValidation {
  static String? profile(Record p) {
    if ((p['name'] as String? ?? '').trim().isEmpty) {
      return 'El nombre es obligatorio';
    }
    if (!['Pregrado', 'Posgrado'].contains(p['level'])) {
      return 'Selecciona un nivel académico';
    }
    final tech = List<String>.from(p['technologies'] ?? []);
    if (tech.isEmpty || tech.length > 15) {
      return 'Ingresa entre 1 y 15 tecnologías';
    }
    if ((p['summary'] as String? ?? '').length > 300) {
      return 'El resumen admite máximo 300 caracteres';
    }
    final github = p['github'] as String? ?? '';
    if (github.isNotEmpty &&
        (!github.startsWith('https://github.com/') ||
            Uri.tryParse(github)?.host != 'github.com')) {
      return 'Enlace de GitHub no válido';
    }
    return null;
  }

  static String? project(Record p) {
    final title = (p['title'] as String? ?? '').trim(),
        description = (p['description'] as String? ?? '').trim();
    if (title.isEmpty || title.length > 80) {
      return 'Título obligatorio, máximo 80 caracteres';
    }
    if (description.isEmpty || description.length > 500) {
      return 'Descripción obligatoria, máximo 500 caracteres';
    }
    if (![
      'Académico',
      'Personal',
      'Laboral',
      'Investigación',
    ].contains(p['category'])) {
      return 'Selecciona una categoría';
    }
    if ((p['technologies'] as List? ?? []).isEmpty) {
      return 'Ingresa al menos una tecnología';
    }
    for (final field in ['url', 'article']) {
      final value = p[field] as String? ?? '';
      if (value.isNotEmpty && !httpsUrl(value)) {
        return 'Los enlaces deben comenzar con HTTPS';
      }
    }
    return null;
  }

  static bool httpsUrl(String text) {
    final uri = Uri.tryParse(text);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }
}

class TalentFilter {
  const TalentFilter({
    this.query = '',
    this.technologies = const [],
    this.level,
    this.available = false,
  });
  final String query;
  final List<String> technologies;
  final String? level;
  final bool available;
  bool matches(Record p) {
    if (p['status'] != 'active') return false;
    final stack = List<String>.from(p['technologies'] ?? [])
        .map((s) => s.toLowerCase())
        .toSet();
    final q = query.trim().toLowerCase();
    return (q.isEmpty ||
            (p['name'] as String? ?? '').toLowerCase().contains(q) ||
            stack.any((s) => s.contains(q))) &&
        (level == null || p['level'] == level) &&
        technologies.every((s) => stack.contains(s.toLowerCase())) &&
        (!available || p['available'] == true);
  }
}
