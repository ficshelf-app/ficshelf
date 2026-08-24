import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/is_web_desktop.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:ficshelf/core/widgets/custom_input_wrapper.dart';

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

    final focusNode = useFocusNode();
    useListenable(focusNode);
    useListenable(inputController);

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .start,
      children: [
        CustomInputWrapper(
          focusNode: focusNode,
          child: InputDecorator(
            isFocused: focusNode.hasFocus,
            isEmpty: tags.value.isEmpty && inputController.text.isEmpty,
            decoration: InputDecoration(floatingLabelBehavior: .always, labelText: labelText),
            child: Column(
              mainAxisSize: .min,
              crossAxisAlignment: .start,
              children: [
                Row(
                  crossAxisAlignment: .center,
                  children: [
                    TextFormField(
                      key: inputKey,
                      controller: inputController,
                      focusNode: focusNode,
                      decoration: InputDecoration(
                        hintText: helperText,
                        border: .none,
                        enabledBorder: .none,
                        focusedBorder: .none,
                        isCollapsed: true,
                        fillColor: Colors.transparent,
                        contentPadding: .zero,
                      ),
                      onFieldSubmitted: addTag,
                    ).expanded(),
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () {
                        if (inputController.text.isNotEmpty) {
                          addTag(inputController.text);
                        }
                      },
                      visualDensity: .compact,
                      splashRadius: 20,
                    ),
                  ],
                ),
                if (tags.value.isNotEmpty)
                  Wrap(
                    spacing: 2.0,
                    runSpacing: kIsWebDesktop ? 4 : -4.0,
                    children: tags.value.map((tag) {
                      return Chip(
                        backgroundColor: context.primaryContainer,
                        label: Text(
                          tag,
                          style: context.bodySmall?.copyWith(color: context.onPrimaryContainer),
                        ),
                        visualDensity: .compact,
                        labelPadding: .zero,
                        padding: const .only(left: 4),
                        deleteIcon: const Icon(Icons.close, size: 16),
                        onDeleted: () => removeTag(tag),
                      );
                    }).toList(),
                  ).paddingOnly(bottom: 8),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
