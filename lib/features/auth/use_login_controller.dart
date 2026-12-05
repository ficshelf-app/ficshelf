import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/features/auth/use_auth_flow.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

const _firstSyncTimeout = Duration(seconds: 30);

typedef LoginControllerState = ({
  TextEditingController emailController,
  TextEditingController passwordController,
  GlobalKey<FormState> formKey,
  String? authErrorMessage,
  bool isSubmitting,
  bool isSyncingLibrary,
  bool biometricsAvailable,
  bool biometricsEnabled,
  ValueChanged<bool> onBiometricsChanged,
  VoidCallback onLogin,
  VoidCallback onLoginOffline,
  VoidCallback onRegisterLink,
});

LoginControllerState useLoginController() {
  final context = useContext();
  final settings = getIt<Settings>();
  final auth = getIt<Auth>();
  final biometricsAvailable = useValueListenable(settings.biometricsAvailable);
  final biometricsEnabled = useValueListenable(settings.biometricsEnabled);
  final syncService = getIt<SyncService>();
  final userService = getIt<UserService>();
  final flow = useAuthFlow();

  final emailController = useTextEditingController();
  final passwordController = useTextEditingController();
  final formKey = useMemoized(GlobalKey<FormState>.new);
  final isSyncingLibrary = useState(false);

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;

    await flow.run(() async {
      await auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      if (!context.mounted) return;
      AppNotifications.show(context, 'Signed in');

      await flow.loadSupabaseUser();
      final userId = userService.onlineUserId;
      if (userId == null || !context.mounted) return;

      isSyncingLibrary.value = true;
      try {
        await syncService.sync(userId).timeout(_firstSyncTimeout, onTimeout: () => 0);
      } finally {
        if (context.mounted) isSyncingLibrary.value = false;
      }
      if (!context.mounted) return;

      if (syncService.lastError.value != null) {
        AppNotifications.showError(
          context,
          "Couldn't sync your library. Pull to refresh to retry.",
        );
      }
      unawaited(context.router.replace(DashboardRoute()));
    });
  }

  return (
    emailController: emailController,
    passwordController: passwordController,
    formKey: formKey,
    authErrorMessage: flow.errorMessage,
    isSubmitting: flow.isBusy,
    isSyncingLibrary: isSyncingLibrary.value,
    biometricsAvailable: biometricsAvailable,
    biometricsEnabled: biometricsEnabled,
    onBiometricsChanged: (bool value) => settings.biometricsEnabled.value = value,
    onLogin: submit,
    onLoginOffline: flow.loginOffline,
    onRegisterLink: () => context.router.replace(const RegisterRoute()),
  );
}
