import 'package:firebase_auth/firebase_auth.dart';

import '../domain/auth_repository.dart';

/// Roles are signed custom claims, never a public Firestore role field.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this.auth);
  final FirebaseAuth auth;
  @override
  Stream<Session?> sessionChanges() =>
      auth.idTokenChanges().asyncMap((user) async {
        if (user == null) return null;
        final token = await user.getIdTokenResult();
        final role = switch (token.claims?['role']) {
          'admin' => UserRole.admin,
          'company' => UserRole.company,
          _ => UserRole.student,
        };
        return Session(user.uid, role);
      });
  @override
  Future<void> signIn(String email, String password) async {
    await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> register(
    String name,
    String email,
    String password,
    UserRole role,
  ) async {
    // A trusted backend must provision company/student claims atomically.
    // Block registration until that callable is deployed; do not misassign roles.
    throw StateError(
      'Registro pendiente de configurar el servicio seguro de roles.',
    );
  }

  @override
  Future<void> resetPassword(String email) =>
      auth.sendPasswordResetEmail(email: email.trim());
  @override
  Future<void> signOut() => auth.signOut();
}
