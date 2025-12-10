import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ClearableTextFormField extends HookWidget {
  final TextEditingController controller;
  final String labelText;
  final String? helperText; // Changed to helperText
  final bool required;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final void Function()? onClear;
  final bool readOnly;
  final VoidCallback? onTap;
  final int? maxLines;
  final bool enabled;
  final Color? backgroundColor;

  const ClearableTextFormField({
    super.key,
    required this.controller,
    required this.labelText,
    this.helperText,
    this.required = false,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.readOnly = false,
    this.onTap,
    this.maxLines = 1,
    this.enabled = true,
    this.backgroundColor,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final isNotEmpty = useState(controller.text.isNotEmpty);

    useEffect(() {
      void listener() {
        isNotEmpty.value = controller.text.isNotEmpty;
      }

      controller.addListener(listener);
      return () => controller.removeListener(listener);
    }, [controller]);

    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        filled: backgroundColor != null,
        fillColor: backgroundColor,
        label: required
            ? RichText(
                text: TextSpan(
                  text: labelText,
                  style: context.bodyMedium,
                  children: [
                    TextSpan(
                      text: " *",
                      style: TextStyle(color: context.error),
                    ),
                  ],
                ),
              )
            : Text(labelText),
        helperText: helperText, // Changed to helperText
        suffixIcon: isNotEmpty.value
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  controller.clear();
                  onClear?.call();
                },
              )
            : null,
      ),
      validator: validator,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      readOnly: readOnly,
      onTap: onTap,
      maxLines: maxLines,
      enabled: enabled, // Pass enabled to TextFormField
    );
  }
}
