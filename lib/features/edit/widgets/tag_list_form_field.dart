import 'package:ficshelf/core/utils/is_web_desktop.dart';
import 'package:ficshelf/core/widgets/m3e_text_field_ex/m3e_text_fields.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class TagListFormField extends HookWidget {
  final ValueChanged<List<String>> onChanged;

  final List<String> initialTags;

  final String? labelText;

  final String? helperText;

  const TagListFormField({
    required this.onChanged,
    required this.labelText,
    required this.helperText,
    required this.initialTags,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tags = useState<List<String>>(initialTags);

    final inputController = useTextEditingController();

    void addTag(String tag) {
      final trimmedTag = tag.trim();
      if (trimmedTag.isNotEmpty && !tags.value.contains(trimmedTag)) {
        tags.value = [...tags.value, trimmedTag];

        inputController.clear();

        onChanged(tags.value);
      }
    }

    void removeTag(String tag) {
      tags.value = tags.value.where((t) => t != tag).toList();

      onChanged(tags.value);
    }

    useEffect(() {
      tags.value = initialTags;

      return null;
    }, [initialTags]);

    final focusNode = useFocusNode();
    useListenable(focusNode);
    useListenable(inputController);

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        M3ETextFieldEx(
          controller: inputController,
          focusNode: focusNode,
          label: labelText,
          supportingText: helperText,
          alwaysFloating: true,
          onSubmitted: addTag,
          trailing: IconButton(
            icon: const Icon(M3EIcons.add_rounded, size: 20),
            onPressed: () {
              if (inputController.text.isNotEmpty) {
                addTag(inputController.text);
              }
            },
            tooltip: 'Add tag',
          ),
          content: tags.value.isEmpty
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 2),
                  child: Wrap(
                    spacing: 2.0,
                    runSpacing: kIsWebDesktop ? 4 : -4.0,
                    children: [
                      for (final tag in tags.value)
                        M3EChip(type: .input, label: tag, onDeleted: () => removeTag(tag)),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}
