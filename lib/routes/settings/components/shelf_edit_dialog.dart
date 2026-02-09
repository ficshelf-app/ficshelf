import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/utils/shelf_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';

class ShelfEditDialog extends HookWidget {
  final Shelf? shelf;

  const ShelfEditDialog({super.key, this.shelf});

  @override
  Widget build(BuildContext context) {
    final nameController = useTextEditingController(text: shelf?.name);
    final descriptionController = useTextEditingController(text: shelf?.description);
    final selectedColor = useState<String?>(shelf?.color);
    final formKey = useMemoized(() => GlobalKey<FormState>());

    final colors = ShelfUtils.shelfColors.keys.toList();

    return CustomDialog(
      icon: shelf == null ? Icons.add_circle_outline_rounded : Icons.edit_rounded,
      title: shelf == null ? 'Add Shelf' : 'Edit Shelf',
      body: shelf == null
          ? 'Create a new shelf to organize your fics.'
          : 'Update the details for this shelf.',
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          children: [
            TextFormField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Name',
                hintText: 'e.g., Favorites, To Read Later',
              ),
              autofocus: shelf == null,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Please enter a name';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description (Optional)',
                hintText: 'What kind of fics go here?',
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 24),
            Text('Shelf Color', style: context.textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: colors.map((colorName) {
                final color = ShelfUtils.parseColor(colorName);
                final isSelected = selectedColor.value == colorName;

                return GestureDetector(
                  onTap: () => selectedColor.value = colorName,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: .circle,
                      border: isSelected
                          ? Border.all(color: context.colorScheme.primary, width: 3)
                          : null,
                    ),
                    child: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: ThemeData.estimateBrightnessForColor(color!) == .dark
                                ? Colors.white
                                : Colors.black,
                          )
                        : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
      primaryActionLabel: shelf == null ? 'Create Shelf' : 'Save Changes',
      primaryActionIcon: shelf == null ? Icons.add_rounded : Icons.save_rounded,
      onPrimaryAction: () {
        if (formKey.currentState!.validate()) {
          Navigator.pop(context, {
            'name': nameController.text,
            'description': descriptionController.text.isEmpty ? null : descriptionController.text,
            'color': selectedColor.value,
          });
        }
      },
      onSecondaryAction: () => Navigator.pop(context),
    );
  }
}
