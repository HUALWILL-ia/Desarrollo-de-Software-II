import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/backend.dart';

import '../../auth/presentation/providers.dart';

import '../../../core/data/app_store.dart';

final storeProvider = Provider<AppStore>(
  (ref) => throw StateError('Almacenamiento no inicializado'),
);
final dbProvider = Provider<FirebaseFirestore?>(
  (ref) => Backend.enabled ? FirebaseFirestore.instance : null,
);
final uidProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider).asData?.value?.uid,
);
