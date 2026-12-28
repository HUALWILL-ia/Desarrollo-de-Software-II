enum UserRole { student, company, admin }

class Session {
  const Session(this.uid, this.role, {this.verified = true, this.email = ''});
  final String uid;
  final UserRole role;

  /// `false` mientras el usuario no abra el enlace de verificación del correo.
  /// Las reglas de Firestore también lo exigen, así que no basta con la UI.
  final bool verified;
  final String email;
}

abstract interface class AuthRepository {
  Stream<Session?> sessionChanges();
  Future<void> signIn(String email, String password);
  Future<void> register(
    String name,
    String email,
    String password,
    UserRole role,
  );
  Future<void> resetPassword(String email);
  Future<void> signOut();

  /// Envía (o reenvía) el enlace de verificación al correo de la sesión.
  Future<void> sendVerification();

  /// Recarga el usuario desde Firebase. Devuelve `true` si ya verificó el
  /// correo y, en ese caso, renueva el token para que las reglas lo vean.
  Future<bool> checkVerification();
}

abstract final class AuthValidation {
  static String? email(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value?.trim() ?? '')
      ? null
      : 'Correo no válido';
  static String? password(String? value) {
    final text = value ?? '';
    return text.length >= 8 &&
            RegExp('[A-Z]').hasMatch(text) &&
            RegExp('[0-9]').hasMatch(text)
        ? null
        : 'La contraseña no cumple los requisitos';
  }

  /// Requisitos de la contraseña con su estado, para mostrarlos en vivo.
  static List<(String, bool)> passwordChecks(String text) => [
    ('8 caracteres o más', text.length >= 8),
    ('Una mayúscula', RegExp('[A-Z]').hasMatch(text)),
    ('Un número', RegExp('[0-9]').hasMatch(text)),
  ];

  /// La confirmación debe coincidir exactamente con la contraseña.
  static String? confirmation(String? value, String password) {
    if (value == null || value.isEmpty) return 'Repite tu contraseña';
    return value == password ? null : 'Las contraseñas no coinciden';
  }

  /// Mensaje en español para los códigos de Firebase Auth.
  static String authError(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'INVALID_LOGIN_CREDENTIALS' => 'Correo o contraseña incorrectos',
    'invalid-email' => 'Correo no válido',
    'user-disabled' => 'Esta cuenta está deshabilitada',
    'email-already-in-use' => 'Este correo ya tiene una cuenta',
    'weak-password' => 'La contraseña no cumple los requisitos',
    'network-request-failed' => 'Necesitas conexión para esta acción',
    'too-many-requests' => 'Demasiados intentos. Intenta más tarde.',
    _ => 'No se pudo completar la operación. Comprueba tus datos.',
  };
}
