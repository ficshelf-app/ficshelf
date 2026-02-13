import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:ficshelf/components/custom/custom_filter_sheet.dart';
import 'package:ficshelf/components/fields/clearable_text_form_field.dart';
import 'package:ficshelf/components/filter/filter_section.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/settings/components/shelf_edit_dialog.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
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
    final shelfDao = getIt<ShelvesDao>();
    final shelvesStream = useMemoized(() => shelfDao.getAllShelvesWithFicCount().watch());
    final shelvesSnapshot = useStream(shelvesStream);

    final selectedIds = useState<Set<String>>(initialSelectedShelfIds.toSet());
    final searchQuery = useState('');
    final searchController = useTextEditingController();
    final debouncer = useMemoized(() => Debouncer(), []);

    final filteredShelves = useMemoized(() {
      if (!shelvesSnapshot.hasData) return <ShelfWithCount>[];
      final query = searchQuery.value.toLowerCase();
      if (query.isEmpty) return shelvesSnapshot.data!;
      return shelvesSnapshot.data!
          .where(
            (s) =>
                s.shelf.name.toLowerCase().contains(query) ||
                (s.shelf.description?.toLowerCase().contains(query) ?? false),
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
      horizontalPadding: 12,
      actions: [
        IconButton(
          onPressed: () async {
            final result = await showDialog<Map<String, dynamic>>(
              context: context,
              builder: (context) => const ShelfEditDialog(),
            );

            if (result != null) {
              final newShelf = await shelfDao.createShelf(
                ShelfCompanion(
                  name: Value(result['name']),
                  description: Value(result['description']),
                  color: Value(result['color']),
                  icon: Value(result['icon']),
                ),
              );

              toggleShelf(newShelf.id);
            }
          },
          icon: const Icon(Icons.add_circle_outline_rounded),
          tooltip: 'Add New Shelf',
          style: IconButton.styleFrom(foregroundColor: context.primary),
        ),
      ],
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          ClearableTextFormField(
            controller: searchController,
            labelText: 'Search Shelves',
            prefixIcon: const Icon(Icons.search_rounded),
            onChanged: (value) {
              debouncer.debounce(
                duration: const Duration(milliseconds: 300),
                onDebounce: () => searchQuery.value = value,
              );
            },
            onClear: () => searchQuery.value = '',
          ).paddingSymmetric(horizontal: 4),
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: 12,
                children: [
                  FilterSection(
                    title: 'Shelves',
                    icon: Icons.bookmark_rounded,
                    child: _ShelvesGrid(
                      shelves: filteredShelves,
                      selectedIds: selectedIds.value,
                      isLoading: shelvesSnapshot.isLoading,
                      searchQuery: searchQuery.value,
                      onToggleShelf: toggleShelf,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            decoration: BoxDecoration(
              borderRadius: .circular(16),
              boxShadow: [
                BoxShadow(
                  color: context.primary.alphaPercent(30),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: FilledButton(
              onPressed: () => Navigator.pop(context, selectedIds.value.toList()),
              style: FilledButton.styleFrom(
                padding: const .symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: .circular(16)),
                textStyle: context.titleMedium?.copyWith(fontWeight: .bold),
              ),
              child: Text(allowMultiple ? 'Select Shelves' : 'Select Shelf'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShelvesGrid extends StatelessWidget {
  final List<ShelfWithCount> shelves;
  final Set<String> selectedIds;
  final bool isLoading;
  final String searchQuery;
  final void Function(String id) onToggleShelf;

  const _ShelvesGrid({
    required this.shelves,
    required this.selectedIds,
    required this.isLoading,
    required this.searchQuery,
    required this.onToggleShelf,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator()).paddingSymmetric(vertical: 20);
    }

    if (shelves.isEmpty) {
      return Center(
        child: Text(
          searchQuery.isEmpty ? 'No shelves found.' : 'No matching shelves.',
          style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.outline),
        ),
      ).paddingSymmetric(vertical: 20);
    }

    return Column(
      spacing: 8,
      children: shelves.map((shelfWithCount) {
        final isSelected = selectedIds.contains(shelfWithCount.shelf.id);
        return _ShelfSelectionCard(
          key: ValueKey(shelfWithCount.shelf.id),
          shelf: shelfWithCount.shelf,
          ficCount: shelfWithCount.ficCount,
          isSelected: isSelected,
          onTap: () => onToggleShelf(shelfWithCount.shelf.id),
        ).animate().fadeIn(delay: 50.ms).slideY(begin: 0.1);
      }).toList(),
    );
  }
}

class _ShelfSelectionCard extends StatelessWidget {
  final Shelf shelf;
  final int ficCount;
  final bool isSelected;
  final VoidCallback onTap;

  const _ShelfSelectionCard({
    super.key,
    required this.shelf,
    required this.ficCount,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final shelfColor = ShelfColors.parseColor(shelf.color) ?? context.primary;

    return AnimatedContainer(
      duration: 200.ms,
      decoration: BoxDecoration(
        color: isSelected ? shelfColor.alphaPercent(10) : context.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? shelfColor : context.outlineVariant.alphaPercent(30),
          width: 1.5,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: shelfColor.alphaPercent(20),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ]
            : [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                // Leading: Icon in colored circle
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: shelfColor.alphaPercent(20),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    ShelfIcons.getIcon(shelf.icon),
                    size: 20,
                    color: shelfColor,
                  ),
                ),
                const SizedBox(width: 12),
                // Middle: Name, description, count
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        shelf.name,
                        style: context.labelLarge?.copyWith(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      // Reserve space for description (always 2 lines worth of height)
                      SizedBox(
                        height: 32,
                        child: Text(
                          shelf.description ?? '',
                          style: context.bodySmall?.copyWith(
                            color: context.colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$ficCount ${ficCount == 1 ? 'fic' : 'fics'}',
                        style: context.labelSmall?.copyWith(
                          color: context.colorScheme.outline,
                        ),
                      ),
                    ],
                  ),
                ),
                // Trailing: Checkmark
                if (isSelected) ...[
                  const SizedBox(width: 8),
                  Icon(
                    Icons.check_circle_rounded,
                    color: shelfColor,
                    size: 24,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
