import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// Values supplied by FlutterFire / --dart-define; never fabricate credentials.
abstract final class Backend {
  static const emulators = bool.fromEnvironment('USE_EMULATORS');
  static const enabled = bool.fromEnvironment('FIREBASE_ENABLED') || emulators;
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
          : const FirebaseOptions(
              apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
              appId: String.fromEnvironment('FIREBASE_APP_ID'),
              messagingSenderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
              projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
              storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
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
