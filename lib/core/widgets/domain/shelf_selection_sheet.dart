import 'dart:async';
import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/utils/shelf_icons.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// A Material 3 Expressive bottom sheet for selecting and organizing shelves.
///
/// Supports multi-select (e.g. tagging a fic with shelves) and single-select
/// (e.g. filtering the library by a shelf). Incorporates vibrant shelf colors,
/// instant debounced search, empty states, and in-place shelf creation.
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
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final shelfDao = getIt<ShelvesDao>();
    final shelvesStream = useMemoized(() => shelfDao.getAllShelvesWithFicCount().watch());
    final shelvesSnapshot = useStream(shelvesStream);

    final selectedIds = useState<Set<String>>(initialSelectedShelfIds.toSet());
    final searchQuery = useState('');
    final searchController = useTextEditingController();
    final searchFocusNode = useFocusNode();
    final debounceTimer = useRef<Timer?>(null);

    useEffect(() {
      return () => debounceTimer.value?.cancel();
    }, const []);

    final allShelves = shelvesSnapshot.data ?? const <ShelfWithStats>[];

    final filteredShelves = useMemoized(() {
      if (!shelvesSnapshot.hasData) return <ShelfWithStats>[];
      final query = searchQuery.value.trim().toLowerCase();
      if (query.isEmpty) return allShelves;
      return allShelves.where((s) {
        final nameMatch = s.shelf.name.toLowerCase().contains(query);
        final descMatch = s.shelf.description?.toLowerCase().contains(query) ?? false;
        return nameMatch || descMatch;
      }).toList();
    }, [shelvesSnapshot.data, searchQuery.value]);

    void toggleShelf(String id) {
      HapticFeedback.selectionClick();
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

    void selectAll() {
      HapticFeedback.selectionClick();
      selectedIds.value = allShelves.map((s) => s.shelf.id).toSet();
    }

    void clearAll() {
      HapticFeedback.selectionClick();
      selectedIds.value = <String>{};
    }

    Future<void> createNewShelf() async {
      final created = await context.router.push<Shelf>(ShelfEditRoute());
      if (created != null && context.mounted) {
        toggleShelf(created.id);
      }
    }

    final selectedCount = selectedIds.value.length;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final bottomInset = math.max(
      AppSpacing.md,
      MediaQuery.paddingOf(context).bottom + AppSpacing.sm,
    );

    return M3ESurface(
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 150),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: viewInsets.bottom),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            // Top Header: Context Title + Action
            Padding(
              padding: const .fromLTRB(AppSpacing.lg, AppSpacing.xs, AppSpacing.sm, AppSpacing.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        Flexible(
                          child: Text(
                            allowMultiple ? 'Select Shelves' : 'Filter by Shelf',
                            style: typeScale.titleLarge.copyWith(
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: .ellipsis,
                          ),
                        ),
                        if (selectedCount > 0) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const .symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.secondaryContainer,
                              borderRadius: .circular(AppRadius.round),
                            ),
                            child: Text(
                              '$selectedCount',
                              style: typeScale.labelSmall.copyWith(
                                color: scheme.onSecondaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  M3EButton.icon(
                    style: .tonal,
                    size: .sm,
                    icon: const Icon(M3EIcons.add_rounded, size: 18),
                    label: const Text('New Shelf'),
                    onPressed: createNewShelf,
                  ),
                ],
              ),
            ),

            // Expressive Search Bar
            Padding(
              padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
              child: M3ESearchBar(
                controller: searchController,
                focusNode: searchFocusNode,
                hintText: 'Search shelves...',
                leading: const Icon(M3EIcons.search_rounded),
                showClearButton: true,
                margin: 0,
                focusedMargin: 0,
                onChanged: (value) {
                  debounceTimer.value?.cancel();
                  if (value.isEmpty) {
                    searchQuery.value = '';
                  } else {
                    debounceTimer.value = Timer(const Duration(milliseconds: 200), () {
                      searchQuery.value = value;
                    });
                  }
                },
              ),
            ),

            // Quick multi-select action row
            if (allowMultiple && allShelves.length > 1)
              Padding(
                padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xxs),
                child: Row(
                  children: [
                    Text(
                      '${filteredShelves.length} of ${allShelves.length} shelves',
                      style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const Spacer(),
                    if (selectedCount < allShelves.length)
                      TextButton(
                        onPressed: selectAll,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const .symmetric(horizontal: AppSpacing.sm),
                        ),
                        child: Text(
                          'Select all',
                          style: typeScale.labelMedium.copyWith(color: scheme.primary),
                        ),
                      ),
                    if (selectedCount > 0)
                      TextButton(
                        onPressed: clearAll,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const .symmetric(horizontal: AppSpacing.sm),
                        ),
                        child: Text(
                          'Clear all',
                          style: typeScale.labelMedium.copyWith(color: scheme.error),
                        ),
                      ),
                  ],
                ),
              ),

            // List Content
            Flexible(
              child: _ShelvesListContent(
                shelves: filteredShelves,
                selectedIds: selectedIds.value,
                allowMultiple: allowMultiple,
                isLoading: shelvesSnapshot.isLoading,
                searchQuery: searchQuery.value,
                totalShelvesCount: allShelves.length,
                onToggleShelf: toggleShelf,
                onCreateShelf: createNewShelf,
                onClearSearch: () {
                  searchController.clear();
                  searchQuery.value = '';
                },
              ),
            ),

            // Pinned Action Bar
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: scheme.outlineVariant.alphaPercent(20), width: 1.0),
                ),
              ),
              padding: EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                bottomInset,
              ),
              child: Row(
                children: [
                  if (allowMultiple) ...[
                    M3EButton(
                      style: .text,
                      size: .md,
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const Spacer(),
                    M3EButton.icon(
                      style: .filled,
                      size: .md,
                      icon: const Icon(M3EIcons.check_rounded, size: 18),
                      label: Text(selectedCount == 0 ? 'Save Selection' : 'Save ($selectedCount)'),
                      onPressed: () => Navigator.pop(context, selectedIds.value.toList()),
                    ),
                  ] else ...[
                    M3EButton(
                      style: .text,
                      size: .md,
                      onPressed: () {
                        if (selectedCount > 0) {
                          Navigator.pop(context, <String>[]);
                        } else {
                          Navigator.pop(context);
                        }
                      },
                      child: Text(selectedCount > 0 ? 'Clear Filter' : 'Cancel'),
                    ),
                    const Spacer(),
                    M3EButton.icon(
                      style: .filled,
                      size: .md,
                      icon: const Icon(M3EIcons.filter_list_rounded, size: 18),
                      label: Text(selectedCount == 0 ? 'Show All Fics' : 'Apply Filter'),
                      onPressed: () => Navigator.pop(context, selectedIds.value.toList()),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShelvesListContent extends StatelessWidget {
  final List<ShelfWithStats> shelves;
  final Set<String> selectedIds;
  final bool allowMultiple;
  final bool isLoading;
  final String searchQuery;
  final int totalShelvesCount;
  final void Function(String id) onToggleShelf;
  final VoidCallback onCreateShelf;
  final VoidCallback onClearSearch;

  const _ShelvesListContent({
    required this.shelves,
    required this.selectedIds,
    required this.allowMultiple,
    required this.isLoading,
    required this.searchQuery,
    required this.totalShelvesCount,
    required this.onToggleShelf,
    required this.onCreateShelf,
    required this.onClearSearch,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    if (isLoading) {
      return const Center(
        child: Padding(padding: .all(AppSpacing.xl), child: M3EProgressIndicator.circular()),
      );
    }

    if (totalShelvesCount == 0) {
      return Center(
        child: Padding(
          padding: const .symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
          child: Column(
            mainAxisSize: .min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer.alphaPercent(30),
                  shape: .circle,
                ),
                child: Icon(Icons.shelves, size: 32, color: scheme.primary),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No shelves yet',
                style: typeScale.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Create shelves to organize your fics into custom reading lists, favorites, and themes.',
                textAlign: TextAlign.center,
                style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.lg),
              M3EButton.icon(
                style: .filled,
                size: .md,
                icon: const Icon(M3EIcons.add_rounded, size: 18),
                label: const Text('Create First Shelf'),
                onPressed: onCreateShelf,
              ),
            ],
          ),
        ),
      );
    }

    if (shelves.isEmpty) {
      return Center(
        child: Padding(
          padding: const .all(AppSpacing.xl),
          child: Column(
            mainAxisSize: .min,
            children: [
              Icon(M3EIcons.search_off_rounded, size: 40, color: scheme.outlineVariant),
              const SizedBox(height: AppSpacing.md),
              Text(
                'No shelves matching "$searchQuery"',
                textAlign: TextAlign.center,
                style: typeScale.bodyMedium.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: AppSpacing.sm),
              M3EButton(
                style: .text,
                size: .sm,
                onPressed: onClearSearch,
                child: const Text('Clear Search'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      controller: PrimaryScrollController.of(context),
      shrinkWrap: true,
      padding: const .symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      itemCount: shelves.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, index) {
        final shelfWithCount = shelves[index];
        final isSelected = selectedIds.contains(shelfWithCount.shelf.id);
        return _ShelfCard(
              key: ValueKey(shelfWithCount.shelf.id),
              shelf: shelfWithCount.shelf,
              ficCount: shelfWithCount.ficCount,
              isSelected: isSelected,
              allowMultiple: allowMultiple,
              onTap: () => onToggleShelf(shelfWithCount.shelf.id),
            )
            .animate()
            .fadeIn(duration: 150.ms, delay: math.min(250, index * 25).ms)
            .slideY(begin: 0.05, duration: 150.ms);
      },
    );
  }
}

class _ShelfCard extends StatelessWidget {
  final Shelf shelf;
  final int ficCount;
  final bool isSelected;
  final bool allowMultiple;
  final VoidCallback onTap;

  const _ShelfCard({
    super.key,
    required this.shelf,
    required this.ficCount,
    required this.isSelected,
    required this.allowMultiple,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;
    final typeScale = theme.typeScale;

    final shelfColor = ShelfColors.parseColor(shelf.color) ?? scheme.primary;
    final hasDescription = shelf.description != null && shelf.description!.trim().isNotEmpty;

    final backgroundColor = isSelected ? shelfColor.alphaPercent(12) : scheme.surfaceContainerLow;
    final borderColor = isSelected
        ? shelfColor.alphaPercent(75)
        : scheme.outlineVariant.alphaPercent(25);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1.0),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: .circular(AppRadius.lg),
          child: Padding(
            padding: const .all(AppSpacing.md),
            child: Row(
              children: [
                // Icon Avatar
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: shelfColor.alphaPercent(18), shape: .circle),
                  child: Icon(ShelfIcons.getIcon(shelf.icon), size: 22, color: shelfColor),
                ),
                const SizedBox(width: AppSpacing.md),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      Text(
                        shelf.name,
                        style: typeScale.titleMedium.copyWith(
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: .ellipsis,
                      ),
                      if (hasDescription) ...[
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          shelf.description!,
                          style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                          maxLines: 1,
                          overflow: .ellipsis,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxs),
                      Row(
                        children: [
                          Icon(
                            Icons.auto_stories_rounded,
                            size: 13,
                            color: scheme.onSurfaceVariant.alphaPercent(70),
                          ),
                          const SizedBox(width: AppSpacing.xxs),
                          Text(
                            '$ficCount ${ficCount == 1 ? 'fic' : 'fics'}',
                            style: typeScale.labelSmall.copyWith(
                              color: scheme.onSurfaceVariant.alphaPercent(80),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: AppSpacing.sm),

                // Trailing Selection Indicator
                _SelectionIndicator(
                  isSelected: isSelected,
                  allowMultiple: allowMultiple,
                  color: shelfColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectionIndicator extends StatelessWidget {
  final bool isSelected;
  final bool allowMultiple;
  final Color color;

  const _SelectionIndicator({
    required this.isSelected,
    required this.allowMultiple,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = M3ETheme.of(context).colorScheme;

    if (allowMultiple) {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: isSelected ? color : Colors.transparent,
          borderRadius: .circular(AppRadius.xs),
          border: Border.all(
            color: isSelected ? color : scheme.outline.alphaPercent(40),
            width: 1.5,
          ),
        ),
        child: isSelected
            ? const Icon(M3EIcons.check_rounded, size: 16, color: Colors.white)
            : null,
      );
    } else {
      return AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          shape: .circle,
          border: Border.all(
            color: isSelected ? color : scheme.outline.alphaPercent(40),
            width: 2.0,
          ),
        ),
        child: isSelected
            ? Center(
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(color: color, shape: .circle),
                ),
              )
            : null,
      );
    }
  }
}
