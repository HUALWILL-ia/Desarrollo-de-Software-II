import 'package:firebase_core/firebase_core.dart';

/// Values supplied by FlutterFire / --dart-define; never fabricate credentials.
abstract final class Backend {
  static const enabled = bool.fromEnvironment('FIREBASE_ENABLED');
  static Future<void> initialize() async {
    if (!enabled) return;
    await Firebase.initializeApp(
      options: const FirebaseOptions(
        apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
        appId: String.fromEnvironment('FIREBASE_APP_ID'),
        messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
        projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
        storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
      ),
    );
  }
}
