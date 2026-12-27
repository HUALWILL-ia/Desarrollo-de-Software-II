import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../../../core/config/backend.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/auth_repository.dart';

/// Admin comes only from signed claims; public roles are immutable user records.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this.auth);
  final FirebaseAuth auth;
  @override
  Stream<Session?> sessionChanges() =>
      auth.idTokenChanges().asyncMap((user) async {
        if (user == null) return null;
        final token = await user.getIdTokenResult();
        if (token.claims?['role'] == 'admin') {
          return Session(user.uid, UserRole.admin);
        }
        final account = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (!account.exists) return null;
        final role = switch (account.data()?['role']) {
          'company' => UserRole.company,
          'student' => UserRole.student,
          _ => throw StateError('Cuenta sin rol válido'),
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
    if (role == UserRole.admin) throw StateError('Rol no permitido');
    if (AuthValidation.email(email) != null ||
        AuthValidation.password(password) != null ||
        name.trim().isEmpty) {
      throw ArgumentError('Datos de registro no válidos');
    }
    final credential = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
            'name': name.trim(),
            'role': role.name,
            'createdAt': FieldValue.serverTimestamp(),
          });
      await credential.user!.updateDisplayName(name.trim());
      await credential.user!.getIdToken(true);
    } catch (_) {
      // No account left with an unintended role if provisioning fails.
      await credential.user!.delete();
      rethrow;
    }
  }

  @override
  Future<void> resetPassword(String email) =>
      auth.sendPasswordResetEmail(email: email.trim());
  @override
  Future<void> signOut() async {
    if (!Backend.emulators) {
      try {
        await FirebaseMessaging.instance.unregister().timeout(
          const Duration(seconds: 3),
        );
      } catch (_) {
        /* Auth logout must still succeed when FCM is unavailable. */
      }
    }
    await auth.signOut();
  }
}
