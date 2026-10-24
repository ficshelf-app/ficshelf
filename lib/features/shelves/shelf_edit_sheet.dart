import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/core/widgets/app_section_header.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/shelves/use_shelf_edit_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfEditSheet extends HookWidget {
  const new({super.key, this.shelfId});
  final String? shelfId;

  static Future<Shelf?> show(BuildContext context, {String? shelfId}) {
    return showM3EModalBottomSheet<Shelf>(
      context: context,
      builder: (_) => ShelfEditSheet(shelfId: shelfId),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = useShelfEditController(shelfId: shelfId);
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final shelfColor = ShelfColors.parseColor(controller.selectedColor.value) ?? scheme.primary;
    final colorNames = ShelfColors.shelfColors.keys.toList();
    final iconNames = ShelfIcons.icons.keys.toList();
    final bottomInset = MediaQuery.paddingOf(context).bottom + AppSpacing.sm;

    void select(ValueNotifier<String?> notifier, String value) {
      HapticFeedback.selectionClick();
      notifier.value = value;
    }

    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        Padding(
          padding: const .fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.sm),
          child: Row(
            spacing: AppSpacing.md,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: shelfColor.alphaPercent(18), shape: .circle),
                child: Icon(
                  ShelfIcons.getIcon(controller.selectedIcon.value),
                  size: 22,
                  color: shelfColor,
                ),
              ),
              Text(
                controller.isExisting ? 'Edit Shelf' : 'New Shelf',
                style: typeScale.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        Flexible(
          child: Form(
            key: controller.formKey,
            child: SingleChildScrollView(
              padding: const .only(bottom: AppSpacing.md),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Padding(
                    padding: const .symmetric(horizontal: AppSpacing.lg),
                    child: Column(
                      spacing: AppSpacing.md,
                      children: [
                        M3ETextFormField(
                          controller: controller.nameController,
                          label: 'Name',
                          isRequired: true,
                          showClearButton: true,
                          validator: (value) =>
                              value == null || value.isEmpty ? 'Please enter a name' : null,
                        ),
                        M3ETextFormField(
                          controller: controller.descriptionController,
                          label: 'Description (Optional)',
                          showClearButton: true,
                        ),
                      ],
                    ),
                  ),
                  const AppSectionHeader(title: 'Color'),
                  _PickerGrid(
                    itemCount: colorNames.length,
                    itemBuilder: (context, index) {
                      final name = colorNames[index];
                      return _ColorSwatch(
                        name: name,
                        color: ShelfColors.shelfColors[name]!,
                        isSelected: controller.selectedColor.value == name,
                        onTap: () => select(controller.selectedColor, name),
                      );
                    },
                  ),
                  const AppSectionHeader(title: 'Icon'),
                  _PickerGrid(
                    itemCount: iconNames.length,
                    itemBuilder: (context, index) {
                      final name = iconNames[index];
                      return _IconTile(
                        name: name,
                        color: shelfColor,
                        isSelected: controller.selectedIcon.value == name,
                        onTap: () => select(controller.selectedIcon, name),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outlineVariant.alphaPercent(20))),
          ),
          padding: EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, bottomInset),
          child: Row(
            children: [
              if (controller.isExisting)
                M3EButton(
                  style: .text,
                  size: .md,
                  onPressed: controller.isWorking.value ? null : controller.delete,
                  decoration: M3EButtonDecoration(
                    foregroundColor: WidgetStateProperty.all(scheme.error),
                  ),
                  child: const Text('Delete'),
                )
              else
                M3EButton(
                  style: .text,
                  size: .md,
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              const Spacer(),
              M3EButton.icon(
                size: .md,
                icon: controller.isWorking.value
                    ? M3ELoadingIndicator(size: 20, color: scheme.onPrimary)
                    : const Icon(M3EIcons.check_rounded, size: 18),
                label: Text(controller.isExisting ? 'Save' : 'Create Shelf'),
                onPressed: controller.isWorking.value ? null : controller.save,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PickerGrid extends StatelessWidget {
  const new({required this.itemCount, required this.itemBuilder});
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const .symmetric(horizontal: AppSpacing.lg),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 48,
        mainAxisSpacing: AppSpacing.xs,
        crossAxisSpacing: AppSpacing.xs,
      ),
      itemCount: itemCount,
      itemBuilder: itemBuilder,
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const new({
    required this.name,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });
  final String name;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: name,
      child: InkResponse(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const .all(3),
          decoration: BoxDecoration(
            shape: .circle,
            border: Border.all(color: isSelected ? scheme.onSurface : Colors.transparent, width: 2),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, shape: .circle),
            child: isSelected
                ? const Center(child: Icon(M3EIcons.check_rounded, size: 18, color: Colors.white))
                : null,
          ),
        ),
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const new({
    required this.name,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });
  final String name;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: name.replaceAll('_', ' '),
      child: InkWell(
        onTap: onTap,
        borderRadius: .circular(AppRadius.md),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: isSelected ? color.alphaPercent(12) : Colors.transparent,
            borderRadius: .circular(AppRadius.md),
            border: Border.all(
              color: isSelected ? color.alphaPercent(75) : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Icon(
            ShelfIcons.icons[name],
            size: 24,
            color: isSelected ? color : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
