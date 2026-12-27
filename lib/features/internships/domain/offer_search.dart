String normalizeOfferText(String text) {
  var s = text.toLowerCase();
  const from = 'áéíóúüñ', to = 'aeiouun';
  for (var i = 0; i < from.length; i++) {
    s = s.replaceAll(from[i], to[i]);
  }
  return s.trim();
}

bool matchesOfferText(
  String query,
  String company,
  String title,
  String description,
) {
  final terms = normalizeOfferText(query)
      .split(RegExp(r'\s+'))
      .where((v) => v.isNotEmpty);
  final content = normalizeOfferText('$company $title $description');
  return terms.every(content.contains);
}
