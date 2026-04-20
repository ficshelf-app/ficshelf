import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/branding_header.dart';
import 'package:ficshelf/components/fields/password_form_field.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:drift/drift.dart' hide Column;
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
    final confirmPasswordFocusNode = useFocusNode();

    final isConfirmPasswordVisible = useState(false);
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final isOfflineLoading = useState(false);
    final isAuthLoading = useState(false);
    final authErrorMessage = useState<String?>(null);

    Future<void> loginAsOffline() async {
      isOfflineLoading.value = true;
      try {
        await userService.loginAsOfflineUser();
        await shelvesDao.createShelf(
          const ShelfCompanion(
            name: Value('Favorites'),
            color: Value('red'),
            icon: Value('favorite'),
          ),
        );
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
              await shelvesDao.createShelf(
                const ShelfCompanion(
                  name: Value('Favorites'),
                  color: Value('red'),
                  icon: Value('favorite'),
                ),
              );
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

    return Scaffold(
      body: SingleChildScrollView(
        padding: const .all(24.0),
        child: Form(
          key: formKey,
          child: PageStorage(
            bucket: PageStorageBucket(),
            child: AutofillGroup(
              child: Column(
                mainAxisAlignment: .center,
                crossAxisAlignment: .stretch,
                children: [
                  const BrandingHeader(
                    title: 'Join FicShelf',
                    subtitle: 'Create an account to start tracking your favorite fics',
                  ),
                  const SizedBox(height: 32),

                  CustomInputWrapper(
                    focusNode: emailFocusNode,
                    child: TextFormField(
                      key: const ValueKey(_emailFieldKey),
                      controller: emailController,
                      focusNode: emailFocusNode,
                      autofillHints: const [AutofillHints.email],
                      keyboardType: .emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your email';
                        }
                        if (!value.contains('@')) {
                          return 'Please enter a valid email';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 16),

                  PasswordFormField(
                    key: const ValueKey(_passwordFieldKey),
                    controller: passwordController,
                  ),
                  const SizedBox(height: 16),

                  CustomInputWrapper(
                    focusNode: confirmPasswordFocusNode,
                    child: TextFormField(
                      key: const ValueKey(_confirmPasswordFieldKey),
                      controller: confirmPasswordController,
                      focusNode: confirmPasswordFocusNode,
                      autofillHints: const [AutofillHints.password],
                      obscureText: !isConfirmPasswordVisible.value,
                      decoration: InputDecoration(
                        labelText: 'Confirm Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            isConfirmPasswordVisible.value
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            isConfirmPasswordVisible.value = !isConfirmPasswordVisible.value;
                          },
                        ),
                      ),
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
                  ),
                  const SizedBox(height: 16),

                  if (authErrorMessage.value != null)
                    Text(
                      authErrorMessage.value!,
                      style: TextStyle(color: context.error, fontWeight: .bold),
                      textAlign: .center,
                    ).paddingOnly(bottom: 16.0),

                  FilledButton(
                    style: FilledButton.styleFrom(padding: const .symmetric(vertical: 16)),
                    onPressed: isSubmitting ? null : submit,
                    child: isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Sign Up', style: TextStyle(fontSize: AppTypeScale.button)),
                  ),
                  const SizedBox(height: 16),

                  TextButton.icon(
                    icon: const Icon(Icons.wifi_off),
                    label: const Text(
                      'Use Offline Account',
                      style: TextStyle(fontSize: AppTypeScale.button),
                    ),
                    onPressed: isSubmitting ? null : loginAsOffline,
                  ),

                  const SizedBox(height: 24),

                  Row(
                    mainAxisAlignment: .center,
                    children: [
                      const Text("Already have an account?"),
                      TextButton(
                        onPressed: () {
                          context.router.replace(const LoginRoute());
                        },
                        child: const Text('Login', style: TextStyle(fontWeight: .bold)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ).toCenter(),
    );
  }
}
