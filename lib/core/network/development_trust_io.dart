import 'dart:io';

import 'package:flutter/foundation.dart';

/// Opt-in local preview only. No certificate is shipped; release builds ignore it.
/// This adds an explicitly provided local CA, never bypasses hostname/chain checks.
Future<void> configureDevelopmentTrust() async {
  const path = String.fromEnvironment('DEV_CA_FILE');
  if (!kDebugMode || path.isEmpty) return;
  if (!path.startsWith('/data/user/0/pe.edu.unsaac.llankay/files/') &&
      !path.startsWith('/data/data/pe.edu.unsaac.llankay/files/')) {
    throw StateError(
      'La CA local debe estar en el directorio privado de la app de depuración.',
    );
  }
  final bytes = await File(path).readAsBytes();
  SecurityContext.defaultContext.setTrustedCertificatesBytes(bytes);
}
