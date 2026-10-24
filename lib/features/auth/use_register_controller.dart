import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_notifications.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/auth/auth_flow_helpers.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef RegisterControllerState = ({
  TextEditingController emailController,
  TextEditingController passwordController,
  TextEditingController confirmPasswordController,
  FocusNode emailFocusNode,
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
  final userService = getIt<UserService>();
  final errorReporter = getIt<ErrorReporter>();
  final shelvesDao = getIt<ShelvesDao>();

  final emailController = useTextEditingController();
  final passwordController = useTextEditingController();
  final confirmPasswordController = useTextEditingController();
  final emailFocusNode = useFocusNode();

  final formKey = useMemoized(GlobalKey<FormState>.new);
  final isOfflineLoading = useState(false);
  final isAuthLoading = useState(false);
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
      await auth.signUp(email: emailController.text.trim(), password: passwordController.text);
      if (!context.mounted) return;
      AppNotifications.showSuccess(context, 'Registration successful!');

      try {
        await userService.loginWithSupabaseUser();
        await createDefaultFavoritesShelf(shelvesDao);
      } catch (e, stackTrace) {
        errorReporter.log(e, stackTrace);
      }

      if (!context.mounted) return;
      unawaited(context.router.replace(DashboardRoute()));
    } on AuthException catch (e) {
      authErrorMessage.value = e.message;
    } catch (_) {
      authErrorMessage.value = 'An unexpected error occurred.';
    } finally {
      isAuthLoading.value = false;
    }
  }

  void onLoginLink() {
    context.router.replace(const LoginRoute());
  }

  return (
    emailController: emailController,
    passwordController: passwordController,
    confirmPasswordController: confirmPasswordController,
    emailFocusNode: emailFocusNode,
    formKey: formKey,
    authErrorMessage: authErrorMessage.value,
    isSubmitting: isAuthLoading.value || isOfflineLoading.value,
    onRegister: submit,
    onLoginOffline: loginAsOffline,
    onLoginLink: onLoginLink,
  );
}
