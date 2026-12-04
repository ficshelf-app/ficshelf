import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/auth/use_register_controller.dart';
import 'package:ficshelf/features/auth/widgets/auth_email_field.dart';
import 'package:ficshelf/features/auth/widgets/auth_form_controls.dart';
import 'package:ficshelf/features/auth/widgets/auth_form_scaffold.dart';
import 'package:ficshelf/features/auth/widgets/auth_password_field.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

@RoutePage()
class RegisterScreen extends HookWidget {
  const new({super.key});
  static const String _emailFieldKey = 'register_email_field';
  static const String _passwordFieldKey = 'register_password_field';
  static const String _confirmPasswordFieldKey = 'register_confirm_password_field';

  @override
  Widget build(BuildContext context) {
    final controller = useRegisterController();

    return AuthFormScaffold(
      formKey: controller.formKey,
      title: 'Join FicShelf',
      subtitle: 'Create an account to start tracking your favorite fics',
      children: [
        AuthEmailField(
          fieldKey: const ValueKey(_emailFieldKey),
          controller: controller.emailController,
          requireValue: true,
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthPasswordField(
          fieldKey: const ValueKey(_passwordFieldKey),
          controller: controller.passwordController,
          textInputAction: .next,
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthPasswordField(
          fieldKey: const ValueKey(_confirmPasswordFieldKey),
          controller: controller.confirmPasswordController,
          label: 'Confirm password',
          onSubmitted: controller.isSubmitting ? null : (_) => controller.onRegister(),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please confirm your password';
            }
            if (value != controller.passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthErrorText(message: controller.authErrorMessage),
        AuthSubmitButton(
          label: 'Sign up',
          icon: M3EIcons.person_add_rounded,
          isSubmitting: controller.isSubmitting,
          onPressed: controller.onRegister,
        ),
        const SizedBox(height: AppSpacing.lg),
        AuthOfflineButton(
          isSubmitting: controller.isSubmitting,
          onPressed: controller.onLoginOffline,
        ),
        const SizedBox(height: AppSpacing.xl),
        AuthRouteLink(
          prompt: 'Already have an account?',
          label: 'Login',
          onPressed: controller.onLoginLink,
        ),
      ],
    );
  }
}
