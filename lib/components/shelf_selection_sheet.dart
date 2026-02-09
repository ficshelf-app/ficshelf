import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/settings/components/shelf_edit_dialog.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ShelfSelectionSheet extends HookWidget {
  final List<String> initialSelectedShelfIds;
  final bool allowMultiple;

  const ShelfSelectionSheet({
    super.key,
    required this.initialSelectedShelfIds,
    this.allowMultiple = true,
  });

  @override
  Widget build(BuildContext context) {
    final shelfService = getIt<ShelfService>();
    final shelvesStream = useMemoized(() => shelfService.watchShelves().watch());
    final shelvesSnapshot = useStream(shelvesStream);

    final selectedIds = useState<Set<String>>(initialSelectedShelfIds.toSet());
    final searchQuery = useState('');
    final searchController = useTextEditingController();

    final filteredShelves = useMemoized(() {
      if (!shelvesSnapshot.hasData) return <Shelf>[];
      final query = searchQuery.value.toLowerCase();
      if (query.isEmpty) return shelvesSnapshot.data!;
      return shelvesSnapshot.data!
          .where(
            (s) =>
                s.name.toLowerCase().contains(query) ||
                (s.description?.toLowerCase().contains(query) ?? false),
          )
          .toList();
    }, [shelvesSnapshot.data, searchQuery.value]);

    void toggleShelf(String id) {
      final newSet = Set<String>.from(selectedIds.value);
      if (newSet.contains(id)) {
        newSet.remove(id);
      } else {
        if (!allowMultiple) {
          newSet.clear();
        }
        newSet.add(id);
      }
      selectedIds.value = newSet;
    }

    return CustomFilterSheet(
      title: 'Select Shelves',
      actions: [
        IconButton(
          onPressed: () async {
            final result = await showDialog<Map<String, dynamic>>(
              context: context,
              builder: (context) => const ShelfEditDialog(),
            );

            if (result != null) {
              final newShelf = await shelfService.createShelf(
                name: result['name'],
                description: result['description'],
                color: result['color'],
                icon: result['icon'],
              );

              toggleShelf(newShelf.id);
            }
          },
          icon: const Icon(Icons.add_circle_outline_rounded),
          tooltip: 'Add New Shelf',
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, selectedIds.value.toList()),
          child: const Text('Done'),
        ),
      ],
      child: Column(
        mainAxisSize: .min,
        children: [
          ClearableTextFormField(controller: searchController, labelText: 'Search Shelves'),
          const SizedBox(height: 16),
          if (shelvesSnapshot.isLoading)
            const Center(child: CircularProgressIndicator()).paddingSymmetric(vertical: 20)
          else if (filteredShelves.isEmpty)
            Center(
              child: Text(
                searchQuery.value.isEmpty ? 'No shelves found.' : 'No matching shelves.',
                style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.outline),
              ),
            ).paddingSymmetric(vertical: 20)
          else
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                itemCount: filteredShelves.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final shelf = filteredShelves[index];
                  final isSelected = selectedIds.value.contains(shelf.id);

                  return Material(
                    color: context.surfaceContainerLow,
                    borderRadius: .circular(12),
                    clipBehavior: .antiAlias,
                    child: CheckboxListTile(
                      value: isSelected,
                      onChanged: (_) => toggleShelf(shelf.id),
                      title: Text(
                        shelf.name,
                        style: context.bodyLarge?.copyWith(fontWeight: .w500),
                      ),
                      subtitle: shelf.description != null
                          ? Text(
                              shelf.description!,
                              style: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
                            )
                          : null,
                      secondary: Container(
                        padding: const .all(8),
                        decoration: BoxDecoration(
                          color: ShelfColors.parseColor(shelf.color)?.withValues(alpha: 0.2),
                          shape: .circle,
                        ),
                        child: Icon(
                          ShelfIcons.getIcon(shelf.icon),
                          color: ShelfColors.parseColor(shelf.color),
                          size: 20,
                        ),
                      ),
                      contentPadding: const .symmetric(horizontal: 16, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                      activeColor: context.primary,
                      checkboxShape: RoundedRectangleBorder(borderRadius: .circular(4)),
                      side: BorderSide(color: context.outline.withValues(alpha: 0.5), width: 1.5),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
