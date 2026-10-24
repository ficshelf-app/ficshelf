import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/features/auth/auth_flow_helpers.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef LoginControllerState = ({
  TextEditingController emailController,
  TextEditingController passwordController,
  FocusNode emailFocusNode,
  GlobalKey<FormState> formKey,
  String? authErrorMessage,
  bool isSubmitting,
  bool biometricsAvailable,
  bool biometricsEnabled,
  ValueChanged<bool> onBiometricsChanged,
  VoidCallback onLogin,
  VoidCallback onLoginOffline,
  VoidCallback onRegisterLink,
});

LoginControllerState useLoginController() {
  final context = useContext();
  final userService = getIt<UserService>();
  final settings = getIt<Settings>();
  final auth = getIt<Auth>();
  final biometricsAvailable = useValueListenable(settings.biometricsAvailable);
  final biometricsEnabled = useValueListenable(settings.biometricsEnabled);
  final syncService = getIt<SyncService>();
  final errorReporter = getIt<ErrorReporter>();
  final shelvesDao = getIt<ShelvesDao>();

  final emailController = useTextEditingController();
  final passwordController = useTextEditingController();
  final emailFocusNode = useFocusNode();
  final formKey = useMemoized(GlobalKey<FormState>.new);
  final isOfflineLoading = useState(false);
  final isAuthLoading = useState(false);
  final isWaitingForSync = useState(false);
  final authErrorMessage = useState<String?>(null);

  Future<void> loginAsOffline() async {
    isOfflineLoading.value = true;
    try {
      await loginAsOfflineUser(userService: userService, shelvesDao: shelvesDao);
      if (!context.mounted) return;
      unawaited(context.router.replace(DashboardRoute()));
    } catch (e, stackTrace) {
      if (!context.mounted) return;
      errorReporter.handle(e, stackTrace, context: context, message: 'Error logging in offline');
    } finally {
      isOfflineLoading.value = false;
    }
  }

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;

    authErrorMessage.value = null;
    isAuthLoading.value = true;
    try {
      await auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      if (!context.mounted) return;
      AppNotifications.showSuccess(context, 'Login successful!');

      try {
        await userService.loginWithSupabaseUser();
      } catch (e, stackTrace) {
        errorReporter.log(e, stackTrace);
      }

      if (!context.mounted) return;
      isWaitingForSync.value = true;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        void onSyncChanged() {
          if (!syncService.isSyncing.value) {
            syncService.isSyncing.removeListener(onSyncChanged);
            isWaitingForSync.value = false;
            if (context.mounted) {
              context.router.replace(DashboardRoute());
            }
          }
        }

        syncService.isSyncing.addListener(onSyncChanged);
        onSyncChanged();
      });
    } on AuthException catch (e) {
      authErrorMessage.value = e.message;
    } catch (_) {
      authErrorMessage.value = 'An unexpected error occurred.';
    } finally {
      isAuthLoading.value = false;
    }
  }

  void onRegisterLink() {
    context.router.replace(const RegisterRoute());
  }

  return (
    emailController: emailController,
    passwordController: passwordController,
    emailFocusNode: emailFocusNode,
    formKey: formKey,
    authErrorMessage: authErrorMessage.value,
    isSubmitting: isAuthLoading.value || isWaitingForSync.value || isOfflineLoading.value,
    biometricsAvailable: biometricsAvailable,
    biometricsEnabled: biometricsEnabled,
    onBiometricsChanged: (bool value) => settings.biometricsEnabled.value = value,
    onLogin: submit,
    onLoginOffline: loginAsOffline,
    onRegisterLink: onRegisterLink,
  );
}
