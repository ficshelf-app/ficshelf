import 'package:ficshelf/core/widgets/fields/m3e_text_form_field_ex.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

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
    Widget field = M3ETextFormFieldEx(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      autofillHints: const [AutofillHints.email],
      keyboardType: .emailAddress,
      label: 'Email',
      leading: const Icon(Icons.email_outlined, size: 20),
      validator: (value) {
        if (requireValue && (value == null || value.isEmpty)) {
          return 'Please enter your email';
        }
        if (value == null || !value.contains('@')) {
          return 'Please enter a valid email';
        }
        return null;
      },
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
