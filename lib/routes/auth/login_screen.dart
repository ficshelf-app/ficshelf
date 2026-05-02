import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/components/fields/password_form_field.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/auth/auth_flow_helpers.dart';
import 'package:ficshelf/routes/auth/components/auth_form_scaffold.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@RoutePage()
class LoginScreen extends HookWidget {
  static const String _emailFieldKey = 'login_email_field';
  static const String _passwordFieldKey = 'login_password_field';
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final isOfflineLoading = useState(false);
    final isAuthLoading = useState(false);
    final isWaitingForSync = useState(false);
    final authErrorMessage = useState<String?>(null);

    Future<void> loginAsOffline() async {
      isOfflineLoading.value = true;
      try {
        await loginAsOfflineUser(userService: userService, shelvesDao: shelvesDao);
        if (!context.mounted) return;
        context.router.replace(DashboardRoute());
      } catch (e, stackTrace) {
        if (!context.mounted) return;
        errorReporter.handle(e, stackTrace, context: context, message: 'Error logging in offline');
      } finally {
        isOfflineLoading.value = false;
      }
    }

    final submit = useCallback(
      () async {
        if (formKey.currentState!.validate()) {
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
                if (syncService.isSyncing.value == false) {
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
      },
      [
        auth,
        authErrorMessage,
        context,
        emailController,
        errorReporter,
        formKey,
        isAuthLoading,
        isWaitingForSync,
        passwordController,
        syncService.isSyncing,
        userService,
      ],
    );

    final isSubmitting = isAuthLoading.value || isWaitingForSync.value || isOfflineLoading.value;

    return AuthFormScaffold(
      formKey: formKey,
      title: 'Welcome Back',
      subtitle: 'Sign in to continue your reading journey',
      headerGap: 48,
      children: [
        AuthEmailField(
          fieldKey: const ValueKey(_emailFieldKey),
          controller: emailController,
          focusNode: emailFocusNode,
          animate: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        PasswordFormField(key: const ValueKey(_passwordFieldKey), controller: passwordController)
            .animate()
            .fadeIn(delay: 500.ms, duration: 600.ms)
            .slideY(begin: 0.1, curve: Curves.easeOut),
        const SizedBox(height: AppSpacing.lg),
        if (biometricsAvailable)
          SwitchListTile(
                title: const Text('Enable Biometric Lock'),
                subtitle: const Text('Use fingerprint/face to unlock app'),
                value: biometricsEnabled,
                onChanged: (bool value) => settings.biometricsEnabled.value = value,
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.fingerprint),
              )
              .animate()
              .fadeIn(delay: 600.ms, duration: 600.ms)
              .slideY(begin: 0.1, curve: Curves.easeOut),
        const SizedBox(height: AppSpacing.lg),
        AuthErrorText(message: authErrorMessage.value),
        AuthSubmitButton(
          label: 'Login',
          isSubmitting: isSubmitting,
          onPressed: submit,
          animate: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthOfflineButton(isSubmitting: isSubmitting, onPressed: loginAsOffline, animate: true),
        const SizedBox(height: AppSpacing.xl),
        AuthRouteLink(
          prompt: "Don't have an account?",
          label: 'Sign up',
          onPressed: () => context.router.replace(const RegisterRoute()),
          animate: true,
        ),
      ],
    );
  }
}
