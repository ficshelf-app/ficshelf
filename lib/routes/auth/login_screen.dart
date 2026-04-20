import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/branding_header.dart';
import 'package:ficshelf/components/fields/password_form_field.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/sync_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:drift/drift.dart' hide Column;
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
                    title: 'Welcome Back',
                    subtitle: 'Sign in to continue your reading journey',
                  ),
                  const SizedBox(height: 48),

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
                            if (value == null || !value.contains('@')) {
                              return 'Please enter a valid email';
                            }
                            return null;
                          },
                        ),
                      )
                      .animate()
                      .fadeIn(delay: 400.ms, duration: 600.ms)
                      .slideY(begin: 0.1, curve: Curves.easeOut),
                  const SizedBox(height: 16),

                  PasswordFormField(
                        key: const ValueKey(_passwordFieldKey),
                        controller: passwordController,
                      )
                      .animate()
                      .fadeIn(delay: 500.ms, duration: 600.ms)
                      .slideY(begin: 0.1, curve: Curves.easeOut),

                  const SizedBox(height: 16),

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
                            : const Text('Login', style: TextStyle(fontSize: AppTypeScale.button)),
                      )
                      .animate()
                      .fadeIn(delay: 700.ms, duration: 600.ms)
                      .slideY(begin: 0.1, curve: Curves.easeOut),
                  const SizedBox(height: 16),

                  TextButton.icon(
                    icon: const Icon(Icons.wifi_off),
                    label: const Text(
                      'Use Offline Account',
                      style: TextStyle(fontSize: AppTypeScale.button),
                    ),
                    onPressed: isSubmitting ? null : loginAsOffline,
                  ).animate().fadeIn(delay: 800.ms, duration: 600.ms),
                  const SizedBox(height: 24),

                  // Register Link
                  Row(
                    mainAxisAlignment: .center,
                    children: [
                      const Text("Don't have an account?"),
                      TextButton(
                        onPressed: () {
                          context.router.replace(const RegisterRoute());
                        },
                        child: const Text('Sign up', style: TextStyle(fontWeight: .bold)),
                      ),
                    ],
                  ).animate().fadeIn(delay: 1.seconds, duration: 600.ms),
                ],
              ),
            ),
          ),
        ),
      ).toCenter(),
    );
  }
}
