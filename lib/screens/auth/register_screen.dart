import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/auth/branding_header.dart';
import 'package:ficshelf/components/forms/password_form_field.dart';
import 'package:ficshelf/hooks/auth_action_hook.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class RegisterScreen extends HookWidget {
  static const String _nameFieldKey = 'register_name_field';
  static const String _emailFieldKey = 'register_email_field';
  static const String _passwordFieldKey = 'register_password_field';
  static const String _confirmPasswordFieldKey = 'register_confirm_password_field';
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final nameController = useTextEditingController();
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final confirmPasswordController = useTextEditingController();

    final isConfirmPasswordVisible = useState(false);
    final formKey = useMemoized(() => GlobalKey<FormState>());

    final auth = useAuth();

    final authAction = useAuthAction(
      () => auth.signUp(
        email: emailController.text.trim(),
        password: passwordController.text,
        data: {'name': nameController.text.trim()},
      ),
      onSuccess: () {
        if (!context.mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Registration successful!')));
<<<<<<< HEAD
=======

        if (userService.canSync()) {
          await repository.fullSync();
        }

        if (!context.mounted) return;
>>>>>>> aaad92e (feat(auth): add form field keys and improve biometric gate UI)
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
          child: PageStorage(
            bucket: PageStorageBucket(),
            child: Column(
              mainAxisAlignment: .center,
              crossAxisAlignment: .stretch,
              children: [
                const BrandingHeader(
                  title: 'Join FicShelf',
                  subtitle: 'Create an account to start tracking your favorite fics',
                ),
                const SizedBox(height: 32),

                TextFormField(
                  key: const ValueKey(_nameFieldKey),
                  controller: nameController,
                  autofillHints: const [AutofillHints.name],
                  textCapitalization: .words,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your name';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  key: const ValueKey(_emailFieldKey),
                  controller: emailController,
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
                const SizedBox(height: 16),

                PasswordFormField(
                  key: const ValueKey(_passwordFieldKey),
                  controller: passwordController,
                ),
                const SizedBox(height: 16),

                TextFormField(
                  key: const ValueKey(_confirmPasswordFieldKey),
                  controller: confirmPasswordController,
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
                        : const Text('Sign Up', style: TextStyle(fontSize: 16)),
                  ),
                ),

                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: .center,
                  children: [
                    const Text("Already have an account?"),
                    TextButton(
                      onPressed: () {
                        context.replace("/login");
                      },
                      child: const Text('Login', style: TextStyle(fontWeight: .bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

<<<<<<< HEAD
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: .center,
                children: [
                  const Text("Already have an account?"),
                  TextButton(
                    onPressed: () {
                      context.replace("/login");
                    },
                    child: const Text('Login', style: TextStyle(fontWeight: .bold)),
                  ),
                ],
              ),
            ],
=======
                TextButton.icon(
                  onPressed: () async {
                    await userService.setLocalMode();
                    if (context.mounted) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(const SnackBar(content: Text('Using app in local mode')));
                      context.replace('/');
                    }
                  },
                  icon: const Icon(Icons.offline_bolt_outlined),
                  label: const Text('Continue without account'),
                ),
              ],
            ),
>>>>>>> aaad92e (feat(auth): add form field keys and improve biometric gate UI)
          ),
        ),
      ).toCenter(),
    );
  }
}
