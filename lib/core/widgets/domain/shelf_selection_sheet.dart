import 'dart:async';

import 'package:ficshelf/core/widgets/m3e_surfaces.dart';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:ficshelf/core/widgets/fields/clearable_text_form_field.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/core/widgets/domain/shelf_edit_dialog.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';

import 'package:material_3_expressive/components/buttons/enums/m3e_button_enums.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_animate/flutter_animate.dart';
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
    final debounceTimer = useRef<Timer?>(null);

    useEffect(() {
      return () => debounceTimer.value?.cancel();
    }, []);

    final filteredShelves = useMemoized(() {
      if (!shelvesSnapshot.hasData) return <ShelfWithStats>[];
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

    return M3ESurface(
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 8, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Select Shelves',
                    style: M3ETheme.of(context).typeScale.headlineSmall.copyWith(
                      fontWeight: .bold,
                      color: M3ETheme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () async {
                    final result = await showDialog<ShelfEditDialogResult>(
                      context: context,
                      builder: (context) => const ShelfEditDialog(),
                    );

                    if (result?.action == .save) {
                      final newShelf = await shelfDao.createShelf(
                        ShelfCompanion(
                          name: Value(result!.name!),
                          description: Value(result.description),
                          color: Value(result.color),
                          icon: Value(result.icon),
                        ),
                      );

                      toggleShelf(newShelf.id);
                    }
                  },
                  icon: const Icon(M3EIcons.add_circle_outline_rounded),
                  tooltip: 'Add New Shelf',
                  style: IconButton.styleFrom(foregroundColor: context.primary),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClearableTextFormField(
              controller: searchController,
              labelText: 'Search Shelves',
              prefixIcon: const Icon(M3EIcons.search_rounded),
              onChanged: (value) {
                debounceTimer.value?.cancel();
                debounceTimer.value = Timer(const Duration(milliseconds: 300), () {
                  searchQuery.value = value;
                });
              },
              onClear: () => searchQuery.value = '',
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: .stretch,
                spacing: AppSpacing.md,
                children: [
                  _ShelvesGrid(
                    shelves: filteredShelves,
                    selectedIds: selectedIds.value,
                    isLoading: shelvesSnapshot.isLoading,
                    searchQuery: searchQuery.value,
                    onToggleShelf: toggleShelf,
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: M3EButton(
              style: M3EButtonStyle.filled,
              size: M3EButtonSize.md,
              onPressed: () => Navigator.pop(context, selectedIds.value.toList()),
              child: const Text('Save Selection'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShelvesGrid extends StatelessWidget {
  final List<ShelfWithStats> shelves;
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
      return const CircularProgressIndicator().toCenter().paddingSymmetric(
        vertical: AppSpacing.lg + AppSpacing.xs,
      );
    }

    if (shelves.isEmpty) {
      return Text(
        searchQuery.isEmpty ? 'No shelves found.' : 'No matching shelves.',
        style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.outline),
      ).toCenter().paddingSymmetric(vertical: AppSpacing.lg + AppSpacing.xs);
    }

    return Column(
      spacing: AppSpacing.sm,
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
        borderRadius: .circular(AppRadius.lg),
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
          borderRadius: .circular(AppRadius.lg),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: shelfColor.alphaPercent(20), shape: .circle),
                child: Icon(ShelfIcons.getIcon(shelf.icon), size: 20, color: shelfColor),
              ),
              const SizedBox(width: AppSpacing.md),

              Column(
                crossAxisAlignment: .start,
                children: [
                  Text(
                    shelf.name,
                    style: context.labelLarge?.copyWith(
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                  if (shelf.description != null && shelf.description!.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      shelf.description!,
                      style: context.bodySmall?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: .ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                  ],
                  Text(
                    '$ficCount ${ficCount == 1 ? 'fic' : 'fics'}',
                    style: context.labelSmall?.copyWith(color: context.colorScheme.outline),
                  ),
                ],
              ).expanded(),

              if (isSelected) ...[
                const SizedBox(width: AppSpacing.sm),
                Icon(Icons.check_circle_rounded, color: shelfColor, size: 24),
              ],
            ],
          ).paddingAll(AppSpacing.md),
        ),
      ),
    );
  }
}
