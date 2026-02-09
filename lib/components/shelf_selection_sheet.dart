import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/settings/components/shelf_edit_dialog.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:ficshelf/utils/shelf_utils.dart';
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
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: filteredShelves.length,
                itemBuilder: (context, index) {
                  final shelf = filteredShelves[index];
                  final isSelected = selectedIds.value.contains(shelf.id);

                  return CheckboxListTile(
                    value: isSelected,
                    onChanged: (_) => toggleShelf(shelf.id),
                    title: Text(shelf.name),
                    subtitle: shelf.description != null ? Text(shelf.description!) : null,
                    secondary: Icon(Icons.shelves, color: ShelfUtils.parseColor(shelf.color)),
                    contentPadding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(borderRadius: .circular(12)),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
