import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../providers/auth_provider.dart';
import '../screens/account_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/gallery_screen.dart';
import '../screens/home_shell.dart';
import '../screens/import_screen.dart';
import '../screens/player_screen.dart';
import '../screens/playlist_detail_screen.dart';
import '../screens/playlists_screen.dart';
import '../screens/welcome_screen.dart';

/// Single source of truth for navigation. Routes change based on whether the
/// user has a valid session.
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/gallery',
    refreshListenable: _AuthRefreshNotifier(ref),
    redirect: (context, state) {
      final userAsync = ref.read(currentUserProvider);

      // While the initial session is being restored, don't redirect yet:
      // otherwise a signed-in user is briefly bounced to /welcome on launch.
      if (userAsync.isLoading && !userAsync.hasValue) return null;

      final user = userAsync.valueOrNull;
      final isAuthRoute = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      final isWelcome = state.matchedLocation == '/welcome';

      if (user == null && !isAuthRoute && !isWelcome) return '/welcome';
      if (user != null && (isAuthRoute || isWelcome)) return '/gallery';
      return null;
    },
    routes: [
      GoRoute(path: '/welcome', builder: (_, __) => const WelcomeScreen()),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterScreen()),
      ShellRoute(
        builder: (_, __, child) => HomeShell(child: child),
        routes: [
          GoRoute(
            path: '/gallery',
            builder: (_, __) => const GalleryScreen(),
          ),
          GoRoute(
            path: '/playlists',
            builder: (_, __) => const PlaylistsScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (_, state) => PlaylistDetailScreen(
                  playlistId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/account',
            builder: (_, __) => const AccountScreen(),
          ),
        ],
      ),
      GoRoute(path: '/player', builder: (_, __) => const PlayerScreen()),
      GoRoute(path: '/import', builder: (_, __) => const ImportScreen()),
    ],
  );
});

class _AuthRefreshNotifier extends ChangeNotifier {
  _AuthRefreshNotifier(Ref ref) {
    ref.listen(currentUserProvider, (_, __) => notifyListeners());
  }
}
