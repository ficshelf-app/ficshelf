import 'package:ficshelf/core/widgets/fields/m3e_text_form_field_ex.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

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

    return M3ETextFormFieldEx(
      key: key,
      controller: controller,
      label: labelText,
      obscureText: !isPasswordVisible.value,
      autofillHints: const [AutofillHints.password],
      leading: const Icon(Icons.lock_outline, size: 20),
      trailing: IconButton(
        icon: Icon(
          isPasswordVisible.value ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          size: 20,
        ),
        onPressed: () {
          isPasswordVisible.value = !isPasswordVisible.value;
        },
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
