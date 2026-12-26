enum UserRole { student, company, admin }

class Session {
  const Session(this.uid, this.role);
  final String uid;
  final UserRole role;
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
}
