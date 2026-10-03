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

    void addTag(String raw) {
      final candidates = raw.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty);
      final newTags = [...tags.value];
      var changed = false;
      for (final candidate in candidates) {
        if (!newTags.contains(candidate)) {
          newTags.add(candidate);
          changed = true;
        }
      }
      if (changed) {
        tags.value = newTags;
        inputController.clear();
        onChanged(newTags);
      } else {
        inputController.clear();
      }
    }

    void removeTag(String tag) {
      final newTags = tags.value.where((t) => t != tag).toList();
      tags.value = newTags;
      onChanged(newTags);
    }

    useEffect(() {
      tags.value = initialTags;
      return null;
    }, [initialTags]);

    final focusNode = useFocusNode();
    useListenable(focusNode);
    useListenable(inputController);

    final hasInput = inputController.text.trim().isNotEmpty;
    final hasTags = tags.value.isNotEmpty;

    return M3ETextField(
      controller: inputController,
      focusNode: focusNode,
      label: labelText,
      placeholder: hasTags ? 'Add another tag...' : null,
      supportingText: helperText,
      iconAlignment: .firstLine,
      onSubmitted: addTag,
      onChanged: (text) {
        if (text.contains(',')) {
          addTag(text);
        }
      },
      trailing: M3EIconButton(
        icon: const Icon(M3EIcons.add_rounded),
        tooltip: 'Add tag',
        variant: .standard,
        size: M3EIconButtonSize.xs,
        onPressed: hasInput ? () => addTag(inputController.text) : null,
      ),
      content: hasTags
          ? Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 4),
              child: M3EChipGroup(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    for (final tag in tags.value)
                      M3EChip(type: .input, label: tag, onDeleted: () => removeTag(tag)),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
