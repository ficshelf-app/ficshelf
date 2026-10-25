import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class AuthEmailField extends StatelessWidget {
  const new({
    required this.fieldKey,
    required this.controller,
    required this.focusNode,
    super.key,
    this.requireValue = false,
    this.animate = false,
  });
  final Key fieldKey;
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool requireValue;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    Widget field = M3ETextFormField(
      key: fieldKey,
      controller: controller,
      focusNode: focusNode,
      autofillHints: const [AutofillHints.email],
      keyboardType: .emailAddress,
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
