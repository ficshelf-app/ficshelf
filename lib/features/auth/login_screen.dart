import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/biometric_lock_switch.dart';
import 'package:ficshelf/features/auth/use_login_controller.dart';
import 'package:ficshelf/features/auth/widgets/auth_email_field.dart';
import 'package:ficshelf/features/auth/widgets/auth_form_controls.dart';
import 'package:ficshelf/features/auth/widgets/auth_form_scaffold.dart';
import 'package:ficshelf/features/auth/widgets/auth_password_field.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class LoginScreen extends HookWidget {
  const new({super.key});
  static const String _emailFieldKey = 'login_email_field';
  static const String _passwordFieldKey = 'login_password_field';

  @override
  Widget build(BuildContext context) {
    final controller = useLoginController();

    return AuthFormScaffold(
      formKey: controller.formKey,
      title: 'Welcome back',
      subtitle: 'Sign in to continue your reading journey',
      headerGap: 48,
      children: [
        AuthEmailField(
          fieldKey: const ValueKey(_emailFieldKey),
          controller: controller.emailController,
          animate: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthPasswordField(
          fieldKey: const ValueKey(_passwordFieldKey),
          controller: controller.passwordController,
          onSubmitted: controller.isSubmitting ? null : (_) => controller.onLogin(),
          animate: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        if (controller.biometricsAvailable)
          M3EList(
            itemCount: 1,
            color: M3ETheme.of(context).colorScheme.surfaceContainerLow,
            itemBuilder: (context, _) => M3EListItem(
              headline: 'Enable biometric lock',
              supportingText: 'Use fingerprint/face to unlock app',
              leading: const Icon(M3EIcons.fingerprint),
              trailing: BiometricLockSwitch(
                value: controller.biometricsEnabled,
                onChanged: controller.onBiometricsChanged,
                semanticLabel: 'enable_biometric_lock',
              ),
            ),
          ).authEntrance(enabled: true, delay: 600.ms),
        const SizedBox(height: AppSpacing.lg),
        AuthErrorText(message: controller.authErrorMessage),
        AuthSubmitButton(
          label: controller.isSyncingLibrary ? 'Syncing your library…' : 'Login',
          icon: M3EIcons.login,
          isSubmitting: controller.isSubmitting,
          onPressed: controller.onLogin,
          animate: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthOfflineButton(
          isSubmitting: controller.isSubmitting,
          onPressed: controller.onLoginOffline,
          animate: true,
        ),
        const SizedBox(height: AppSpacing.xl),
        AuthRouteLink(
          prompt: "Don't have an account?",
          label: 'Sign up',
          onPressed: controller.onRegisterLink,
          animate: true,
        ),
      ],
    );
  }
}
