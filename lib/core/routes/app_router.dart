import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../screens/auth/login_screen.dart';
import '../../screens/auth/register_screen.dart';
import '../../screens/home/peserta_home_screen.dart';
import '../../screens/home/petugas_home_screen.dart';

/// Konfigurasi GoRouter dengan route `'/'`, role redirect guard (`peserta` & `petugas`),
/// serta transisi `CustomTransitionPage` halus tanpa redirect loop.
class AppRouter {
  AppRouter({required AuthProvider authProvider})
      : _authProvider = authProvider,
        router = _createRouter(authProvider);

  // Disimpan untuk kontrak dependensi dengan AuthProvider.
  // ignore: unused_field
  final AuthProvider _authProvider;
  final GoRouter router;

  static GoRouter _createRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: '/',
      refreshListenable: authProvider,
      redirect: (context, state) {
        if (!authProvider.isInitialized) return null;

        final location = state.matchedLocation;
        final isRoot = location == '/';
        final isAuthRoute = location == '/login' || location == '/register';

        if (!authProvider.isAuthenticated) {
          if (isRoot) return '/login';
          return isAuthRoute ? null : '/login';
        }

        final role = authProvider.user!.role;
        if (isRoot || isAuthRoute) {
          return role.homeRoute;
        }

        if (role == UserRole.peserta && location.startsWith('/petugas')) {
          return '/peserta';
        }
        if (role == UserRole.petugas && location.startsWith('/peserta')) {
          return '/petugas';
        }

        return null;
      },
      routes: [
        GoRoute(
          path: '/',
          pageBuilder: (context, state) => _buildSmoothPage(
            state: state,
            child: const LoginScreen(),
          ),
        ),
        GoRoute(
          path: '/login',
          pageBuilder: (context, state) => _buildSmoothPage(
            state: state,
            child: const LoginScreen(),
          ),
        ),
        GoRoute(
          path: '/register',
          pageBuilder: (context, state) => _buildSmoothPage(
            state: state,
            child: const RegisterScreen(),
          ),
        ),
        GoRoute(
          path: '/peserta',
          pageBuilder: (context, state) => _buildSmoothPage(
            state: state,
            child: const PesertaHomeScreen(),
          ),
        ),
        GoRoute(
          path: '/petugas',
          pageBuilder: (context, state) => _buildSmoothPage(
            state: state,
            child: const PetugasHomeScreen(),
          ),
        ),
      ],
    );
  }

  static CustomTransitionPage<void> _buildSmoothPage({
    required GoRouterState state,
    required Widget child,
  }) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      child: child,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeOutCubic,
        );
        final offsetAnimation = Tween<Offset>(
          begin: const Offset(0.025, 0),
          end: Offset.zero,
        ).animate(curved);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: offsetAnimation,
            child: child,
          ),
        );
      },
    );
  }
}
