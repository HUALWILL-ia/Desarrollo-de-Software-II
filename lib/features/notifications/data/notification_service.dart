import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/config/backend.dart';

@pragma('vm:entry-point')
Future<void> backgroundMessage(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) await Backend.initialize();
}

class NotificationService {
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<RemoteMessage>? messages;
  StreamSubscription<String>? tokens;
  void start() {
    if (!Backend.enabled || Backend.emulators) return;
    FirebaseMessaging.onBackgroundMessage(backgroundMessage);
    messages = FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title;
      if (title != null) {
        messengerKey.currentState?.showSnackBar(SnackBar(content: Text(title)));
      }
    });
    tokens = FirebaseMessaging.instance.onRegistered.listen((token) async {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('devices')
            .doc(token)
            .set({'token': token, 'enabled': true});
      }
    });
  }

  Future<void> dispose() async {
    await messages?.cancel();
    await tokens?.cancel();
  }
}
