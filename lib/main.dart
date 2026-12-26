import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/backend.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/data/app_store.dart';
import 'features/portfolio/presentation/providers.dart';
import 'features/settings/presentation/settings_page.dart';
import 'features/notifications/data/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Hive.initFlutter();
    await Backend.initialize();
    final box = await Hive.openBox<dynamic>('llankay_v1');
    final prefs = Preferences(await SharedPreferences.getInstance());
    final store = AppStore(
      box,
      Backend.enabled ? FirebaseFirestore.instance : null,
      Backend.enabled ? FirebaseAuth.instance : null,
    );
    final notifications = NotificationService();
    notifications.start();
    runApp(
      ProviderScope(
        overrides: [
          storeProvider.overrideWithValue(store),
          preferencesProvider.overrideWithValue(prefs),
        ],
        child: LlankayApp(notifications: notifications),
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text(
              'No se pudo iniciar Llank’ay. Revisa almacenamiento y configuración Firebase.',
            ),
          ),
        ),
      ),
    );
  }
}

class LlankayApp extends ConsumerWidget {
  const LlankayApp({super.key, this.notifications});
  final NotificationService? notifications;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(preferencesProvider);
    return ListenableBuilder(
      listenable: prefs,
      builder: (_, _) => MaterialApp.router(
        title: 'Llank’ay',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: notifications?.messengerKey,
        theme: AppTheme.light,
        darkTheme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppTheme.wine,
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        themeMode: prefs.theme,
        routerConfig: ref.watch(routerProvider),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.textScalerOf(context).scale(1) * prefs.scale,
            ),
          ),
          child: child!,
        ),
      ),
    );
  }
}
