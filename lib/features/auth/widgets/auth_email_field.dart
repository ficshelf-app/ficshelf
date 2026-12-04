import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/auth/widgets/auth_form_controls.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AuthEmailField extends StatelessWidget {
  const new({
    required this.fieldKey,
    required this.controller,
    super.key,
    this.requireValue = false,
    this.animate = false,
  });
  final Key fieldKey;
  final TextEditingController controller;
  final bool requireValue;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return M3ETextFormField(
      key: fieldKey,
      controller: controller,
      autofillHints: const [AutofillHints.email],
      keyboardType: .emailAddress,
      textInputAction: .next,
      label: 'Email',
      leading: const Icon(M3EIcons.email_outlined, size: AppIconSize.md),
      validator: (value) {
        if (requireValue && (value == null || value.isEmpty)) {
          return 'Please enter your email';
        }
        if (value == null || !value.contains('@')) {
          return 'Please enter a valid email';
        }
        return null;
      },
    ).authEntrance(enabled: animate, delay: 400.ms);
  }
}
