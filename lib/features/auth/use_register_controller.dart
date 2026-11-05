import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/features/auth/use_auth_flow.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

typedef RegisterControllerState = ({
  TextEditingController emailController,
  TextEditingController passwordController,
  TextEditingController confirmPasswordController,
  GlobalKey<FormState> formKey,
  String? authErrorMessage,
  bool isSubmitting,
  VoidCallback onRegister,
  VoidCallback onLoginOffline,
  VoidCallback onLoginLink,
});

RegisterControllerState useRegisterController() {
  final context = useContext();
  final auth = getIt<Auth>();
  final flow = useAuthFlow();

  final emailController = useTextEditingController();
  final passwordController = useTextEditingController();
  final confirmPasswordController = useTextEditingController();
  final formKey = useMemoized(GlobalKey<FormState>.new);

  Future<void> submit() async {
    if (!formKey.currentState!.validate()) return;

    await flow.run(() async {
      await auth.signUp(email: emailController.text.trim(), password: passwordController.text);
      if (!context.mounted) return;
      AppNotifications.showSuccess(context, 'Registration successful!');

      await flow.loadSupabaseUser();

      if (!context.mounted) return;
      unawaited(context.router.replace(DashboardRoute()));
    });
  }

  return (
    emailController: emailController,
    passwordController: passwordController,
    confirmPasswordController: confirmPasswordController,
    formKey: formKey,
    authErrorMessage: flow.errorMessage,
    isSubmitting: flow.isBusy,
    onRegister: submit,
    onLoginOffline: flow.loginOffline,
    onLoginLink: () => context.router.replace(const LoginRoute()),
  );
}
