import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Configuración del backend Firebase de Llank'ay.
///
/// Hay tres formas de arrancar la app:
///
/// 1. **Sin configuración** (`flutter run`): no se inicializa Firebase y el
///    login explica por qué no se puede entrar. No se simulan cuentas.
/// 2. **Proyecto real** (`flutter run --dart-define-from-file=firebase.local.json`):
///    los valores salen del `google-services.json` del proyecto con
///    `tool/generar_firebase_local.ps1`. Ese archivo está en `.gitignore` y se
///    comparte con el equipo por un canal privado, nunca en el repositorio.
/// 3. **Emuladores** (`--dart-define=USE_EMULATORS=true`): proyecto
///    `demo-llankay` en la propia máquina, con datos sintéticos.
abstract final class Backend {
  static const emulators = bool.fromEnvironment('USE_EMULATORS');
  static const _requested = bool.fromEnvironment('FIREBASE_ENABLED');

  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  /// Opcional: el plan gratuito (Spark) no tiene bucket de Storage.
  static const _bucket = String.fromEnvironment('FIREBASE_STORAGE_BUCKET');

  /// Valores obligatorios que faltan cuando se pidió el proyecto real.
  static List<String> get missing => [
    if (_apiKey.isEmpty) 'FIREBASE_API_KEY',
    if (_appId.isEmpty) 'FIREBASE_APP_ID',
    if (_senderId.isEmpty) 'FIREBASE_SENDER_ID',
    if (_projectId.isEmpty) 'FIREBASE_PROJECT_ID',
  ];

  /// `true` si la app debe usar Firebase (real o emuladores).
  static bool get enabled => emulators || (_requested && missing.isEmpty);

  /// Mensaje para el login cuando Firebase no está activo; `null` si lo está.
  static String? get problem {
    if (enabled) return null;
    if (_requested) {
      return 'Faltan valores en firebase.local.json: ${missing.join(', ')}.';
    }
    return 'Firebase no está configurado. Ejecuta la app con '
        '--dart-define-from-file=firebase.local.json.';
  }

  /// Proyecto al que está conectada la app (se muestra en Ajustes).
  static String get projectId => emulators ? 'demo-llankay' : _projectId;

  /// `true` si hay bucket de Storage (solo con el plan Blaze o emuladores).
  static bool get hasStorage => emulators || _bucket.isNotEmpty;

  static Future<void> initialize() async {
    if (!enabled) return;
    await Firebase.initializeApp(
      options: emulators
          ? const FirebaseOptions(
              apiKey: 'demo-emulator-only',
              appId: '1:123456789:android:demo',
              messagingSenderId: '123456789',
              projectId: 'demo-llankay',
              storageBucket: 'demo-llankay.appspot.com',
            )
          : FirebaseOptions(
              apiKey: _apiKey,
              appId: _appId,
              messagingSenderId: _senderId,
              projectId: _projectId,
              storageBucket: _bucket.isEmpty ? null : _bucket,
            ),
    );
    if (emulators) {
      const host = String.fromEnvironment(
        'EMULATOR_HOST',
        defaultValue: '127.0.0.1',
      );
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
      await FirebaseStorage.instance.useStorageEmulator(host, 9199);
    }
  }
}
