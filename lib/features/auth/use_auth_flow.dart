import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef AuthFlow = ({
  String? errorMessage,
  bool isBusy,
  Future<void> Function(Future<void> Function() attempt) run,
  Future<void> Function() loginOffline,
  Future<void> Function() loadSupabaseUser,
});

AuthFlow useAuthFlow() {
  final context = useContext();
  final userService = getIt<UserService>();
  final errorReporter = getIt<ErrorReporter>();

  final isOfflineLoading = useState(false);
  final isAuthLoading = useState(false);
  final errorMessage = useState<String?>(null);

  Future<void> run(Future<void> Function() attempt) async {
    errorMessage.value = null;
    isAuthLoading.value = true;
    try {
      await attempt();
    } on AuthException catch (e) {
      errorMessage.value = e.message;
    } catch (_) {
      errorMessage.value = 'An unexpected error occurred.';
    } finally {
      isAuthLoading.value = false;
    }
  }

  Future<void> loginOffline() async {
    isOfflineLoading.value = true;
    try {
      await userService.loginAsOfflineUser();
      if (!context.mounted) return;
      unawaited(context.router.replace(DashboardRoute()));
    } catch (e, stackTrace) {
      if (!context.mounted) return;
      errorReporter.handle(e, stackTrace, context: context, message: 'Error logging in offline');
    } finally {
      isOfflineLoading.value = false;
    }
  }

  Future<void> loadSupabaseUser() async {
    try {
      await userService.loginWithSupabaseUser();
    } catch (e, stackTrace) {
      errorReporter.log(e, stackTrace);
    }
  }

  return (
    errorMessage: errorMessage.value,
    isBusy: isAuthLoading.value || isOfflineLoading.value,
    run: run,
    loginOffline: loginOffline,
    loadSupabaseUser: loadSupabaseUser,
  );
}
