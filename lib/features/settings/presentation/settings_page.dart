import '../../../core/widgets/app_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/config/backend.dart';
import '../../../core/widgets/app_shell.dart';
import '../../auth/presentation/providers.dart';
import '../../portfolio/presentation/providers.dart';

class Preferences extends ChangeNotifier {
  Preferences(this.prefs);
  final SharedPreferences prefs;
  String get language => prefs.getString('language') ?? 'es';
  ThemeMode get theme => ThemeMode.values[prefs.getInt('theme') ?? 0];
  double get scale => prefs.getDouble('scale') ?? 1;
  bool get notifications => prefs.getBool('notifications') ?? false;
  Future<void> setLanguage(String value) async {
    await prefs.setString('language', value);
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode value) async {
    await prefs.setInt('theme', value.index);
    notifyListeners();
  }

  Future<void> setScale(double value) async {
    await prefs.setDouble('scale', value);
    notifyListeners();
  }

  Future<void> setNotifications(bool value) async {
    await prefs.setBool('notifications', value);
    notifyListeners();
  }
}

final preferencesProvider = Provider<Preferences>(
  (ref) => throw StateError('Preferencias no inicializadas'),
);

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});
  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  bool busy = false;
  Future<void> notifications(bool enabled) async {
    if (!Backend.enabled) {
      notice(context, 'Firebase no configurado');
      return;
    }
    setState(() => busy = true);
    try {
      final messaging = FirebaseMessaging.instance;
      if (enabled) {
        final permission = await messaging.requestPermission();
        if (permission.authorizationStatus == AuthorizationStatus.denied) {
          throw StateError('Permiso denegado');
        }
        final registered = messaging.onRegistered.first.timeout(
          const Duration(seconds: 15),
        );
        await messaging.register();
        final token = await registered;
        await ref
            .read(dbProvider)!
            .collection('users')
            .doc(ref.read(uidProvider))
            .collection('devices')
            .doc(token)
            .set({'token': token, 'enabled': true});
      } else {
        await messaging.unregister();
      }
      await ref.read(preferencesProvider).setNotifications(enabled);
    } catch (_) {
      if (mounted) {
        notice(
          context,
          'No se pudo activar notificaciones. Revisa conexión y permisos.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(preferencesProvider);
    return AppShell(
      title: prefs.language == 'qu' ? 'Wakichiy' : 'Ajustes',
      child: ListenableBuilder(
        listenable: prefs,
        builder: (_, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            ListTile(
              leading: const CircleAvatar(child: Icon(Icons.person_outline)),
              title: Text(
                Backend.enabled
                    ? FirebaseAuth.instance.currentUser?.email ?? 'Cuenta'
                    : 'Cuenta',
              ),
              subtitle: Text(
                Backend.enabled
                    ? 'Proyecto Firebase: ${Backend.projectId}'
                    : 'Sin Firebase',
              ),
            ),
            const SizedBox(height: 24),
            Text(prefs.language == 'qu' ? 'Rimay' : 'Idioma'),
            DropdownButton<String>(
              value: prefs.language,
              items: const [
                DropdownMenuItem(value: 'es', child: AppText('Español')),
                DropdownMenuItem(
                  value: 'qu',
                  child: AppText('Runasimi (Quechua)'),
                ),
              ],
              onChanged: (v) => prefs.setLanguage(v!),
            ),
            const Text(
              'Traducción inicial; requiere revisión por hablante nativo.',
              style: TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 20),
            Text(prefs.language == 'qu' ? 'Rikchaynin' : 'Modo de apariencia'),
            DropdownButton<ThemeMode>(
              value: prefs.theme,
              items: const [
                DropdownMenuItem(
                  value: ThemeMode.system,
                  child: AppText('Automático'),
                ),
                DropdownMenuItem(
                  value: ThemeMode.light,
                  child: AppText('Claro'),
                ),
                DropdownMenuItem(
                  value: ThemeMode.dark,
                  child: AppText('Oscuro'),
                ),
              ],
              onChanged: (v) => prefs.setTheme(v!),
            ),
            const SizedBox(height: 20),
            Text(
              prefs.language == 'qu'
                  ? 'Qillqap hatun kaynin'
                  : 'Tamaño de texto',
            ),
            Slider(
              value: prefs.scale,
              min: 1,
              max: 1.6,
              divisions: 6,
              label: '${(prefs.scale * 100).round()}%',
              onChanged: prefs.setScale,
            ),
            SwitchListTile(
              title: Text(
                prefs.language == 'qu' ? 'Willakuykuna' : 'Notificaciones',
              ),
              subtitle: const AppText('Mensajes y actividad del perfil'),
              value: prefs.notifications,
              onChanged: busy ? null : notifications,
            ),
            TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => const AlertDialog(
                  title: AppText('Privacidad y seguridad'),
                  content: Text(
                    'Tu correo y teléfono son privados por defecto. Activa su visibilidad desde Editar perfil. Los datos públicos consultados se conservan en caché para uso sin conexión.',
                  ),
                ),
              ),
              child: const AppText('Privacidad y seguridad'),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () async {
                try {
                  await ref.read(authProvider)?.signOut();
                } catch (_) {
                  if (context.mounted) {
                    notice(context, 'No se pudo cerrar sesión');
                  }
                }
              },
              child: Text(prefs.language == 'qu' ? 'Lluqsiy' : 'Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
