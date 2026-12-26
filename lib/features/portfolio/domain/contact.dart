import 'portfolio.dart';

/// Only fields explicitly made public may be used by device contact actions.
List<Uri> contactUris(Record profile) {
  final email = profile['shareEmail'] == true
      ? profile['email'] as String? ?? ''
      : '';
  final phone = profile['sharePhone'] == true
      ? profile['phone'] as String? ?? ''
      : '';
  return [
    if (email.isNotEmpty)
      Uri(
        scheme: 'mailto',
        path: email,
        query:
            'subject=${Uri.encodeComponent('Interés en tu perfil en Llank’ay')}',
      ),
    if (phone.isNotEmpty) Uri(scheme: 'tel', path: phone),
  ];
}
