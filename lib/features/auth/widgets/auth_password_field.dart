import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/auth/widgets/auth_form_controls.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AuthPasswordField extends StatelessWidget {
  const new({
    required this.fieldKey,
    required this.controller,
    super.key,
    this.label = 'Password',
    this.validator = _validateLength,
    this.textInputAction = .done,
    this.onSubmitted,
    this.animate = false,
  });
  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final bool animate;

  static String? _validateLength(String? value) =>
      value == null || value.length < 6 ? 'Password must be at least 6 characters' : null;

  @override
  Widget build(BuildContext context) {
    return M3ETextFormField(
      key: fieldKey,
      controller: controller,
      label: label,
      obscureText: true,
      showPasswordToggle: true,
      textInputAction: textInputAction,
      onSubmitted: onSubmitted,
      autofillHints: const [AutofillHints.password],
      leading: const Icon(M3EIcons.lock_outline, size: AppIconSize.md),
      validator: validator,
    ).authEntrance(enabled: animate, delay: 500.ms);
  }
}
