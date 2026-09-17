import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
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

    return M3ETextFormField(
      key: key,
      controller: controller,
      label: labelText,
      obscureText: !isPasswordVisible.value,
      autofillHints: const [AutofillHints.password],
      leading: const Icon(Icons.lock_outline, size: 20),
      // Inline tap target sized to the input line: a default IconButton's
      // 48x48 tap target inflates the field past its 56px minHeight.
      trailing: SizedBox(
        width: 24,
        height: 24,
        child: InkWell(
          onTap: () {
            isPasswordVisible.value = !isPasswordVisible.value;
          },
          borderRadius: .circular(12),
          child: Icon(
            isPasswordVisible.value ? Icons.visibility_off_outlined : Icons.visibility_outlined,
            size: 18,
          ),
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
