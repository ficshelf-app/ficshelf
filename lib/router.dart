import 'package:fic_tracker/screens/edit_fic_details_screen.dart';
import 'package:fic_tracker/screens/auth/register_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:fic_tracker/screens/main_layout.dart';
import 'package:fic_tracker/screens/auth/login_screen.dart';
import 'package:fic_tracker/screens/fic_details_screen.dart';
import 'package:fic_tracker/models/fic_doc.dart'; // Import FicDoc

final router = GoRouter(
  redirect: (BuildContext context, GoRouterState state) {
    final bool loggedIn = FirebaseAuth.instance.currentUser != null;
    final bool loggingIn =
        state.matchedLocation == '/login' ||
        state.matchedLocation == "/register";

    if (!loggedIn) {
      return loggingIn ? null : '/login';
    }

    if (loggingIn) {
      return '/';
    }

    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (context, state) => const MainLayout()),
    GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (context, state) => const RegisterScreen(),
    ),
    GoRoute(
      path: '/fic/:ficId',
      builder: (context, state) {
        final ficId = state.pathParameters['ficId']!;
        return FicDetailsScreen(ficId: ficId);
      },
    ),
    GoRoute(
      path: '/add_fic',
      builder: (context, state) =>
          EditFicDetailsScreen(url: state.uri.queryParameters['url']),
    ),
    GoRoute(
      path: '/edit_fic_details',
      builder: (context, state) {
        final args = state.extra as Map<String, dynamic>;
        final ficToEdit = args['ficToEdit'] as FicDoc;
        final ficIdToEdit = args['ficIdToEdit'] as String;
        return EditFicDetailsScreen(
          ficToEdit: ficToEdit,
          ficIdToEdit: ficIdToEdit,
        );
      },
    ),
  ],
);
