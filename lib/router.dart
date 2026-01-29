import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/screens/about_screen.dart';
import 'package:ficshelf/screens/auth/login_screen.dart';
import 'package:ficshelf/screens/auth/logout_screen.dart';
import 'package:ficshelf/screens/auth/register_screen.dart';
import 'package:ficshelf/screens/dashboard/dashboard_screen.dart';
import 'package:ficshelf/screens/fic/deleted_screen.dart';
import 'package:ficshelf/screens/fic/details_screen.dart';
import 'package:ficshelf/screens/fic/edit_screen.dart';
import 'package:ficshelf/screens/fic/library_screen.dart';
import 'package:ficshelf/screens/main_layout.dart';
import 'package:ficshelf/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final router = GoRouter(
  redirect: (BuildContext context, GoRouterState state) {
    final bool loggedIn = getIt<UserService>().isLoggedIn.value;
    final bool loggingIn =
        state.matchedLocation == '/login' || state.matchedLocation == "/register";

    if (!loggedIn) {
      return loggingIn ? null : '/login';
    }

    if (loggingIn) {
      return '/';
    }

    return null;
  },
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MainLayout(navigationShell: navigationShell),
      branches: [
        StatefulShellBranch(
          routes: [GoRoute(path: '/', builder: (context, state) => const DashboardScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/fics', builder: (context, state) => const FicLibraryScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen())],
        ),
      ],
    ),

    GoRoute(path: '/about', builder: (context, state) => const AboutScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
    GoRoute(path: '/logout', builder: (context, state) => const LogoutScreen()),
    GoRoute(
      path: '/fics/details/:ficId',
      builder: (context, state) {
        final ficId = state.pathParameters['ficId']!;
        return FicDetailsScreen(ficId: ficId);
      },
    ),
    GoRoute(
      path: '/fics/add',
      builder: (context, state) => FicEditScreen(url: state.uri.queryParameters['url']),
    ),
    GoRoute(
      path: '/fics/edit',
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        final ficToEdit = args['ficToEdit'] as Fic;
        final ficIdToEdit = args['ficIdToEdit'] as String;
        return FicEditScreen(ficToEdit: ficToEdit, ficIdToEdit: ficIdToEdit);
      },
    ),
    GoRoute(path: '/fics/deleted', builder: (context, state) => const DeletedFicsScreen()),
  ],
);
