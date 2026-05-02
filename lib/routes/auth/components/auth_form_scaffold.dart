import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/branding_header.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AuthFormScaffold extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final String title;
  final String subtitle;
  final double headerGap;
  final List<Widget> children;

  const AuthFormScaffold({
    super.key,
    required this.formKey,
    required this.title,
    required this.subtitle,
    required this.children,
    this.headerGap = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const .all(AppSpacing.xl),
        child: Form(
          key: formKey,
          child: PageStorage(
            bucket: PageStorageBucket(),
            child: AutofillGroup(
              child: Column(
                mainAxisAlignment: .center,
                crossAxisAlignment: .stretch,
                children: [
                  BrandingHeader(title: title, subtitle: subtitle),
                  SizedBox(height: headerGap),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ).toCenter(),
    );
  }
}

class AuthEmailField extends StatelessWidget {
  final Key fieldKey;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool requireValue;
  final bool animate;

  const AuthEmailField({
    super.key,
    required this.fieldKey,
    required this.controller,
    required this.focusNode,
    this.requireValue = false,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget field = CustomInputWrapper(
      focusNode: focusNode,
      child: TextFormField(
        key: fieldKey,
        controller: controller,
        focusNode: focusNode,
        autofillHints: const [AutofillHints.email],
        keyboardType: .emailAddress,
        decoration: const InputDecoration(
          labelText: 'Email',
          prefixIcon: Icon(Icons.email_outlined),
        ),
        validator: (value) {
          if (requireValue && (value == null || value.isEmpty)) {
            return 'Please enter your email';
          }
          if (value == null || !value.contains('@')) {
            return 'Please enter a valid email';
          }
          return null;
        },
      ),
    );

    if (animate) {
      field = field
          .animate()
          .fadeIn(delay: 400.ms, duration: 600.ms)
          .slideY(begin: 0.1, curve: Curves.easeOut);
    }

    return field;
  }
}

class AuthErrorText extends StatelessWidget {
  final String? message;

  const AuthErrorText({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final text = message;
    if (text == null) return const SizedBox.shrink();

    return Text(
      text,
      style: TextStyle(color: context.error, fontWeight: .bold),
      textAlign: .center,
    ).paddingOnly(bottom: AppSpacing.lg);
  }
}

class AuthSubmitButton extends StatelessWidget {
  final String label;
  final bool isSubmitting;
  final VoidCallback onPressed;
  final bool animate;

  const AuthSubmitButton({
    super.key,
    required this.label,
    required this.isSubmitting,
    required this.onPressed,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget button = FilledButton(
      style: FilledButton.styleFrom(padding: const .symmetric(vertical: AppSpacing.lg)),
      onPressed: isSubmitting ? null : onPressed,
      child: isSubmitting
          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
          : Text(label, style: const TextStyle(fontSize: AppTypeScale.button)),
    );

    if (animate) {
      button = button
          .animate()
          .fadeIn(delay: 700.ms, duration: 600.ms)
          .slideY(begin: 0.1, curve: Curves.easeOut);
    }

    return button;
  }
}

class AuthOfflineButton extends StatelessWidget {
  final bool isSubmitting;
  final VoidCallback onPressed;
  final bool animate;

  const AuthOfflineButton({
    super.key,
    required this.isSubmitting,
    required this.onPressed,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget button = TextButton.icon(
      icon: const Icon(Icons.wifi_off),
      label: const Text('Use Offline Account', style: TextStyle(fontSize: AppTypeScale.button)),
      onPressed: isSubmitting ? null : onPressed,
    );

    if (animate) {
      button = button.animate().fadeIn(delay: 800.ms, duration: 600.ms);
    }

    return button;
  }
}

class AuthRouteLink extends StatelessWidget {
  final String prompt;
  final String label;
  final VoidCallback onPressed;
  final bool animate;

  const AuthRouteLink({
    super.key,
    required this.prompt,
    required this.label,
    required this.onPressed,
    this.animate = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget link = Row(
      mainAxisAlignment: .center,
      children: [
        Text(prompt),
        TextButton(
          onPressed: onPressed,
          child: Text(label, style: const TextStyle(fontWeight: .bold)),
        ),
      ],
    );

    if (animate) {
      link = link.animate().fadeIn(delay: 1.seconds, duration: 600.ms);
    }

    return link;
  }
}
