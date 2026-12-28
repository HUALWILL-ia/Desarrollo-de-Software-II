/// Fechas legibles en español, en la hora local del teléfono.
const monthsShort = [
  'ene', 'feb', 'mar', 'abr', 'may', 'jun',
  'jul', 'ago', 'sep', 'oct', 'nov', 'dic',
];

/// «27 dic 2026».
String shortDate(DateTime date) =>
    '${date.day} ${monthsShort[date.month - 1]} ${date.year}';

/// «27 dic 2026, 18:23» a partir de milisegundos desde la época.
String dateTime(int millis) {
  final date = DateTime.fromMillisecondsSinceEpoch(millis);
  String two(int n) => n.toString().padLeft(2, '0');
  return '${shortDate(date)}, ${two(date.hour)}:${two(date.minute)}';
}
