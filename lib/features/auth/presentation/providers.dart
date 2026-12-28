import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/backend.dart';
import '../data/firebase_auth_repository.dart';
import '../domain/auth_repository.dart';

final authProvider = Provider<AuthRepository?>(
  (ref) =>
      Backend.enabled ? FirebaseAuthRepository(FirebaseAuth.instance) : null,
);
final sessionProvider = StreamProvider<Session?>(
  (ref) => ref.watch(authProvider)?.sessionChanges() ?? Stream.value(null),
);
String homeFor(UserRole role) => switch (role) {
  UserRole.student => '/student/profile',
  UserRole.company => '/search',
  UserRole.admin => '/admin',
};
String? redirectFor(Session? session, String path) {
  final public = path == '/login' || path == '/register';
  if (session == null) return public ? null : '/login';
  // Sin correo verificado solo se puede estar en la pantalla de verificación.
  if (!session.verified) return path == '/verify' ? null : '/verify';
  if (path == '/verify') {
    return session.role == UserRole.student
        ? '/student/profile/edit'
        : homeFor(session.role);
  }
  final home = homeFor(session.role);
  // Al iniciar sesión se entra al inicio del rol (el estudiante, a su
  // portafolio). El editor solo se abre al salir de /verify, es decir, justo
  // después de crear la cuenta, cuando aún no hay portafolio.
  if (public) return home;
  if ((path.startsWith('/company') && session.role != UserRole.company) ||
      (path.startsWith('/student') && session.role != UserRole.student) ||
      (path.startsWith('/admin') && session.role != UserRole.admin) ||
      (path == '/favorites' && session.role != UserRole.company)) {
    return home;
  }
  return null;
}
