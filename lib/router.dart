import 'package:animations/animations.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/auth/login_screen.dart';
import 'package:ficshelf/routes/auth/logout_screen.dart';
import 'package:ficshelf/routes/auth/register_screen.dart';
import 'package:ficshelf/routes/dashboard/dashboard_screen.dart';
import 'package:ficshelf/routes/fics/deleted/deleted_screen.dart';
import 'package:ficshelf/routes/fics/details/details_screen.dart';
import 'package:ficshelf/routes/fics/edit/edit_screen.dart';
import 'package:ficshelf/routes/fics/library/library_screen.dart';
import 'package:ficshelf/routes/layout.dart';
import 'package:ficshelf/routes/settings/about_screen.dart';
import 'package:ficshelf/routes/settings/settings_screen.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

final router = GoRouter(
  redirect: (BuildContext context, GoRouterState state) {
    final bool loggedIn = getIt<UserService>().currentUser.value != null;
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
      builder: (context, state, navigationShell) => Layout(navigationShell: navigationShell),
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

    GoRoute(
      path: '/about',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const AboutScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) =>
            FadeThroughTransition(
              animation: animation,
              secondaryAnimation: secondaryAnimation,
              child: child,
            ),
      ),
    ),
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const LoginScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) => SharedAxisTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          transitionType: .horizontal,
          child: child,
        ),
      ),
    ),
    GoRoute(
      path: '/register',
      pageBuilder: (context, state) => CustomTransitionPage(
        key: state.pageKey,
        child: const RegisterScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) => SharedAxisTransition(
          animation: animation,
          secondaryAnimation: secondaryAnimation,
          transitionType: .horizontal,
          child: child,
        ),
      ),
    ),
    GoRoute(path: '/logout', builder: (context, state) => const LogoutScreen()),
    GoRoute(
      path: '/fics/details/:ficId',
      pageBuilder: (context, state) {
        final ficId = state.pathParameters['ficId']!;
        return CustomTransitionPage(
          key: state.pageKey,
          child: FicDetailsScreen(ficId: ficId),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              SharedAxisTransition(
                animation: animation,
                secondaryAnimation: secondaryAnimation,
                transitionType: .scaled,
                child: child,
              ),
        );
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
