import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class PasswordFormField extends HookWidget {
  final TextEditingController controller;
  final String labelText;
  final FormFieldValidator<String>? validator;

  const PasswordFormField({
    super.key,
    required this.controller,
    this.labelText = 'Password',
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    final isPasswordVisible = useState(false);

    return TextFormField(
      key: key,
      controller: controller,
      obscureText: !isPasswordVisible.value,
      autofillHints: const [AutofillHints.password],
      decoration: InputDecoration(
        labelText: labelText,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          icon: Icon(
            isPasswordVisible.value ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          ),
          onPressed: () {
            isPasswordVisible.value = !isPasswordVisible.value;
          },
        ),
      ),
      validator:
          validator ??
          (value) {
            if (value == null || value.length < 6) {
              return 'Password must be at least 6 characters';
            }
            return null;
          },
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: PasswordFormField)
Widget buildPasswordFormFieldUseCase(BuildContext context) {
  return Padding(
    padding: const EdgeInsets.all(16.0),
    child: HookBuilder(
      builder: (context) {
        final controller = useTextEditingController();
        return PasswordFormField(controller: controller);
      },
    ),
  );
}

