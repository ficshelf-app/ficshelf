import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/forms/password_form_field.dart';
import 'package:ficshelf/hooks/biometric_setting_hook.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/hooks/auth_action_hook.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class LoginScreen extends HookWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final auth = useAuth();
    final biometricSetting = useBiometricSetting();

    final authAction = useAuthAction(
      () => auth.signInWithPassword(
        email: emailController.text.trim(),
        password: passwordController.text,
      ),
      onSuccess: () {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Login successful!')));
        context.replace('/');
      },
    );

    void submit() {
      if (formKey.currentState!.validate()) {
        authAction.run();
      }
    }

    return Scaffold(
      body: SingleChildScrollView(
        padding: const .all(24.0),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisAlignment: .center,
            crossAxisAlignment: .stretch,
            children: [
              Icon(Icons.lock_outline_rounded, size: 80, color: context.primary),
              const SizedBox(height: 32),

              Text(
                'Welcome Back',
                textAlign: .center,
                style: context.headlineMedium?.copyWith(
                  fontWeight: .bold,
                  color: context.onSurface,
                ),
              ),
              const SizedBox(height: 48),

              TextFormField(
                controller: emailController,
                autofillHints: const [AutofillHints.email],
                keyboardType: TextInputType.emailAddress,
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
              const SizedBox(height: 24),

              PasswordFormField(controller: passwordController),

              const SizedBox(height: 16),

              if (biometricSetting.isAvailable)
                SwitchListTile(
                  title: const Text('Enable Biometric Lock'),
                  subtitle: const Text('Use fingerprint/face to unlock app'),
                  value: biometricSetting.isEnabled,
                  onChanged: biometricSetting.setEnabled,
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(Icons.fingerprint),
                ),

              const SizedBox(height: 16),

              if (authAction.errorMessage.value != null)
                Text(
                  authAction.errorMessage.value!,
                  style: TextStyle(color: context.error, fontWeight: .bold),
                  textAlign: .center,
                ).paddingOnly(bottom: 16.0),

              ValueListenableBuilder(
                valueListenable: authAction.isLoading,
                builder: (context, isLoading, child) => FilledButton(
                  style: FilledButton.styleFrom(padding: const .symmetric(vertical: 16)),
                  onPressed: isLoading ? null : submit,
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Login', style: TextStyle(fontSize: 16)),
                ),
              ),
              const SizedBox(height: 24),

              // Register Link
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text("Don't have an account?"),
                  TextButton(
                    onPressed: () {
                      context.replace('/register');
                    },
                    child: const Text('Sign up', style: TextStyle(fontWeight: .bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ).toCenter(),
    );
  }
}
