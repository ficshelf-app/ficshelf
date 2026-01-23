import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/screens/about_screen.dart';
import 'package:ficshelf/screens/auth/login_screen.dart';
import 'package:ficshelf/screens/auth/register_screen.dart';
import 'package:ficshelf/screens/dashboard/dashboard_screen.dart';
import 'package:ficshelf/screens/fic/details_screen.dart';
import 'package:ficshelf/screens/fic/edit_screen.dart';
import 'package:ficshelf/screens/fic/list_screen.dart';
import 'package:ficshelf/screens/main_layout.dart';
import 'package:ficshelf/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final router = GoRouter(
  redirect: (BuildContext context, GoRouterState state) {
    final auth = useAuth();

    final bool loggedIn = auth.currentSession != null;
    final bool loggingIn =
        state.matchedLocation == '/login' || state.matchedLocation == "/register";
    final bool loggingOut = state.matchedLocation == '/logout';

    if (loggingOut) {
      while (context.canPop()) {
        context.pop();
      }

      Supabase.instance.client.auth.signOut();
      return '/login';
    }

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
          routes: [GoRoute(path: '/fics', builder: (context, state) => const FicListScreen())],
        ),
        StatefulShellBranch(
          routes: [GoRoute(path: '/settings', builder: (context, state) => const SettingsScreen())],
        ),
      ],
    ),

    GoRoute(path: '/about', builder: (context, state) => const AboutScreen()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(path: '/register', builder: (context, state) => const RegisterScreen()),
    GoRoute(
      path: '/fic/:ficId',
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
  ],
);
