import '../../features/internships/presentation/internships_page.dart';
import '../../features/internships/presentation/company_pages.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_page.dart';
import '../../features/auth/presentation/verify_email_page.dart';
import '../../features/notifications/presentation/notifications_page.dart';
import '../../features/auth/presentation/providers.dart';
import '../../features/portfolio/presentation/profile_page.dart';
import '../../features/portfolio/presentation/profile_edit_page.dart';
import '../../features/projects/presentation/project_edit_page.dart';
import '../../features/search/presentation/search_page.dart';
import '../../features/favorites/presentation/favorites_page.dart';
import '../../features/admin/presentation/admin_page.dart';
import '../../features/settings/presentation/settings_page.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    initialLocation: '/login',
    refreshListenable: refresh,
    redirect: (_, state) =>
        redirectFor(ref.read(sessionProvider).asData?.value, state.uri.path),
    routes: [
      GoRoute(path: '/login', builder: (_, _) => const AuthPage()),
      GoRoute(
        path: '/register',
        builder: (_, _) => const AuthPage(register: true),
      ),
      GoRoute(path: '/verify', builder: (_, _) => const VerifyEmailPage()),
      GoRoute(path: '/student/profile', builder: (_, _) => const ProfilePage()),
      GoRoute(
        path: '/student/profile/edit',
        builder: (_, _) => const ProfileEditPage(),
      ),
      GoRoute(
        path: '/student/project/new',
        builder: (_, _) => const ProjectEditPage(),
      ),
      GoRoute(
        path: '/student/project/:id/edit',
        builder: (_, state) => ProjectEditPage(id: state.pathParameters['id']),
      ),
      GoRoute(path: '/internships', builder: (_, _) => const InternshipsPage()),
      GoRoute(
        path: '/company/location',
        builder: (_, _) => const CompanyLocationPage(),
      ),
      GoRoute(
        path: '/company/internship/new',
        builder: (_, _) => const InternshipEditPage(),
      ),
      GoRoute(
        path: '/company/internship/:id/edit',
        builder: (_, state) =>
            InternshipEditPage(id: state.pathParameters['id']),
      ),
      GoRoute(path: '/search', builder: (_, _) => const SearchPage()),
      GoRoute(
        path: '/profile/:id',
        builder: (_, state) => ProfilePage(id: state.pathParameters['id']),
      ),
      GoRoute(path: '/favorites', builder: (_, _) => const FavoritesPage()),
      GoRoute(path: '/admin', builder: (_, _) => const AdminPage()),
      GoRoute(path: '/settings', builder: (_, _) => const SettingsPage()),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsPage(),
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
