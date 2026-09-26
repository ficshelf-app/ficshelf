import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/core/widgets/fields/clearable_text_form_field.dart';
import 'package:ficshelf/features/shelves/use_shelf_edit_controller.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';

@RoutePage()
class ShelfEditScreen extends HookWidget {
  final String? shelfId;

  const ShelfEditScreen({super.key, @QueryParam() this.shelfId});

  @override
  Widget build(BuildContext context) {
    final controller = useShelfEditController(shelfId: shelfId);
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    final colors = ShelfColors.shelfColors.keys.toList();
    final icons = ShelfIcons.icons.keys.toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => context.router.maybePop<Shelf>(),
        ),
        title: Text(controller.isExisting ? 'Edit Shelf' : 'Add Shelf'),
      ),
      body: Form(
        key: controller.formKey,
        child: SingleChildScrollView(
          padding: const .all(AppSpacing.xl),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              ClearableTextFormField(
                controller: controller.nameController,
                labelText: 'Name',
                helperText: 'e.g., Favorites, To Read Later',
                required: true,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Please enter a name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              ClearableTextFormField(
                controller: controller.descriptionController,
                labelText: 'Description (Optional)',
                helperText: 'What kind of fics go here?',
                maxLines: 1,
              ),
              const SizedBox(height: 24),
              Text('Icon', style: typeScale.titleSmall),
              const SizedBox(height: 8),
              Container(
                height: 200,
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.outline.alphaPercent(20)),
                  borderRadius: .circular(M3EShapes.small),
                ),
                child: GridView.builder(
                  padding: const .all(8),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 6,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                  ),
                  itemCount: icons.length,
                  itemBuilder: (context, index) {
                    final iconName = icons[index];
                    final iconData = ShelfIcons.icons[iconName]!;
                    final isSelected = controller.selectedIcon.value == iconName;

                    return InkWell(
                      onTap: () => controller.selectedIcon.value = iconName,
                      borderRadius: .circular(M3EShapes.small),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? scheme.primary.alphaPercent(10) : Colors.transparent,
                          borderRadius: .circular(M3EShapes.small),
                          border: isSelected ? Border.all(color: scheme.primary, width: 2) : null,
                        ),
                        child: Icon(
                          iconData,
                          color: isSelected ? scheme.primary : scheme.onSurfaceVariant,
                          size: 24,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              Text('Shelf Color', style: typeScale.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: colors.map((colorName) {
                  final color = ShelfColors.parseColor(colorName);
                  final isSelected = controller.selectedColor.value == colorName;

                  return Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color,
                      shape: .circle,
                      border: isSelected ? Border.all(color: scheme.primary, width: 3) : null,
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
                  ).onTap(() => controller.selectedColor.value = colorName);
                }).toList(),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar:
          Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  0,
                  AppSpacing.xl,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
                ),
                // Height-constrained like the shell bar: the floating
                // toolbar's internal Align otherwise stretches the
                // bottomNavigationBar slot and centers the pill vertically.
                child: SizedBox(
                  height: AppChrome.toolbarHeight,
                  child: Align(
                    alignment: .bottomCenter,
                    child: M3EToolbar(
                      labelMode: .always,
                      actions: [
                        M3EToolbarAction(
                          icon: M3EIcons.save_rounded,
                          label: 'Save',
                          onPressed: controller.save,
                          enabled: !controller.isWorking.value,
                          active: true,
                        ),
                        if (controller.isExisting)
                          M3EToolbarAction(
                            icon: M3EIcons.delete_rounded,
                            onPressed: () => controller.delete(),
                            enabled: !controller.isWorking.value,
                            isDestructive: true,
                          ),
                      ],
                    ),
                  ),
                ),
              )
              .animate(target: controller.isWorking.value ? 0 : 1)
              .fadeIn(begin: 0, duration: 220.ms)
              .slideY(begin: 1.2, end: 0, duration: 420.ms, curve: Curves.easeOutBack),
    );
  }
}
