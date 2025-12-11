import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class TagListFormField extends HookWidget {
  final ValueChanged<List<String>> onChanged;

  final List<String> initialTags;

  final String? labelText;

  final String? helperText;

  const TagListFormField({
    required this.onChanged,
    this.initialTags = const [],
    this.labelText,
    this.helperText = 'Add a tag (e.g., "Dart", "Flutter")',
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final tags = useState<List<String>>(initialTags);

    final inputController = useTextEditingController();

    final inputKey = useMemoized(() => GlobalKey<FormFieldState>());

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

    return InputDecorator(
      decoration: InputDecoration(
        labelText: labelText,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              TextFormField(
                key: inputKey,
                controller: inputController,
                decoration: InputDecoration.collapsed(hintText: helperText),
                onFieldSubmitted: addTag,
              ).expanded(),
              IconButton(
                icon: const Icon(Icons.add),
                onPressed: () {
                  if (inputController.text.isNotEmpty) {
                    addTag(inputController.text);
                  }
                },
                visualDensity: VisualDensity.compact,
                splashRadius: 20,
              ),
            ],
          ),
          if (tags.value.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8.0),
              child: Wrap(
                spacing: 4.0,
                runSpacing: -6.0,
                children: tags.value.map((tag) {
                  return Chip(
                    backgroundColor: context.primaryContainer,
                    label: Text(
                      tag,
                      style: context.bodySmall?.copyWith(
                        color: context.onPrimaryContainer,
                      ),
                    ),
                    visualDensity: VisualDensity.compact,
                    labelPadding: EdgeInsets.zero,
                    padding: const EdgeInsets.only(left: 4),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () => removeTag(tag),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
}
