import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/welcome_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/login',
    routes: [GoRoute(path: '/login', builder: (_, _) => const WelcomePage())],
  );
  ref.onDispose(router.dispose);
  return router;
});
