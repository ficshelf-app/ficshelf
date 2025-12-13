import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/forms/password_form_field.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
import 'package:fic_tracker/hooks/auth_action_hook.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class RegisterScreen extends HookWidget {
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
            crossAxisAlignment: .stretch,
            children: [
              Text(
                'Join Us!',
                style: context.headlineMedium?.copyWith(fontWeight: .bold, color: context.primary),
              ),
              const SizedBox(height: 8),
              Text('Create an account to get started.', style: context.bodyMedium),
              const SizedBox(height: 32),

              TextFormField(
                controller: nameController,
                autofillHints: const [AutofillHints.name],
                textCapitalization: TextCapitalization.words,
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
                controller: emailController,
                autofillHints: const [AutofillHints.email],
                keyboardType: TextInputType.emailAddress,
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

              PasswordFormField(controller: passwordController),
              const SizedBox(height: 16),

              TextFormField(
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
                mainAxisAlignment: MainAxisAlignment.center,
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
          ),
        ),
      ).toCenter(),
    );
  }
}
