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
  final bool readOnly;
  final VoidCallback? onTap;
  final int? maxLines;
  final bool enabled; // New parameter

  const ClearableTextFormField({
    super.key,
    required this.controller,
    required this.labelText,
    this.helperText, // Changed to helperText
    this.required = false,
    this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.readOnly = false,
    this.onTap,
    this.maxLines = 1,
    this.enabled = true, // Default to true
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
        label: required
            ? RichText(
                text: TextSpan(
                  text: labelText,
                  style: DefaultTextStyle.of(context).style,
                  children: const [
                    TextSpan(
                      text: " *",
                      style: TextStyle(color: Colors.red),
                    ),
                  ],
                ),
              )
            : Text(labelText),
        helperText: helperText, // Changed to helperText
        suffixIcon: isNotEmpty.value && !readOnly
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  controller.clear();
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
