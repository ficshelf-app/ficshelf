import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/components/fields/password_form_field.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/auth/auth_flow_helpers.dart';
import 'package:ficshelf/routes/auth/components/auth_form_scaffold.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

@RoutePage()
class RegisterScreen extends HookWidget {
  static const String _emailFieldKey = 'register_email_field';
  static const String _passwordFieldKey = 'register_password_field';
  static const String _confirmPasswordFieldKey = 'register_confirm_password_field';
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = getIt<Auth>();
    final userService = getIt<UserService>();
    final errorReporter = getIt<ErrorReporter>();
    final shelvesDao = getIt<ShelvesDao>();

    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final confirmPasswordController = useTextEditingController();
    final emailFocusNode = useFocusNode();

    final formKey = useMemoized(() => GlobalKey<FormState>());
    final isOfflineLoading = useState(false);
    final isAuthLoading = useState(false);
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
            await auth.signUp(
              email: emailController.text.trim(),
              password: passwordController.text,
            );
            if (!context.mounted) return;
            AppNotifications.showSuccess(context, 'Registration successful!');

            try {
              await userService.loginWithSupabaseUser();
              await createDefaultFavoritesShelf(shelvesDao);
            } catch (e, stackTrace) {
              errorReporter.log(e, stackTrace);
            }

            if (!context.mounted) return;
            context.router.replace(DashboardRoute());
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
        passwordController,
        shelvesDao,
        userService,
      ],
    );

    final isSubmitting = isAuthLoading.value || isOfflineLoading.value;

    return AuthFormScaffold(
      formKey: formKey,
      title: 'Join FicShelf',
      subtitle: 'Create an account to start tracking your favorite fics',
      children: [
        AuthEmailField(
          fieldKey: const ValueKey(_emailFieldKey),
          controller: emailController,
          focusNode: emailFocusNode,
          requireValue: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        PasswordFormField(key: const ValueKey(_passwordFieldKey), controller: passwordController),
        const SizedBox(height: AppSpacing.lg),
        PasswordFormField(
          key: const ValueKey(_confirmPasswordFieldKey),
          controller: confirmPasswordController,
          labelText: 'Confirm Password',
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please confirm your password';
            }
            if (value != passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthErrorText(message: authErrorMessage.value),
        AuthSubmitButton(label: 'Sign Up', isSubmitting: isSubmitting, onPressed: submit),
        const SizedBox(height: AppSpacing.lg),
        AuthOfflineButton(isSubmitting: isSubmitting, onPressed: loginAsOffline),
        const SizedBox(height: AppSpacing.xl),
        AuthRouteLink(
          prompt: 'Already have an account?',
          label: 'Login',
          onPressed: () => context.router.replace(const LoginRoute()),
        ),
      ],
    );
  }
}
