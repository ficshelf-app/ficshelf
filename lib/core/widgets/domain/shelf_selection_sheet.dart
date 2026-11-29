import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/app_haptics.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/utils/user_message.dart';
import 'package:ficshelf/core/widgets/app_state_view.dart';
import 'package:ficshelf/core/widgets/domain/shelf_icon.dart';
import 'package:ficshelf/core/widgets/sheet_chrome.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ShelfSelectionSheet extends HookWidget {
  const new({
    required this.initialSelectedShelfIds,
    required this.onCreateShelf,
    super.key,
    this.allowMultiple = true,
  });
  final List<String> initialSelectedShelfIds;
  final Future<Shelf?> Function(BuildContext) onCreateShelf;
  final bool allowMultiple;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    final shelfDao = getIt<ShelvesDao>();
    final shelvesStream = useMemoized(() => shelfDao.getAllShelvesWithFicCount().watch());
    final shelvesSnapshot = useStream(shelvesStream);
    final searchFocusNode = useFocusNode();
    final selection = _useShelfSelection(
      initialSelectedShelfIds: initialSelectedShelfIds,
      allowMultiple: allowMultiple,
    );

    final allShelves = shelvesSnapshot.data ?? const <ShelfWithStats>[];

    final filteredShelves = useMemoized(() {
      if (!shelvesSnapshot.hasData) return <ShelfWithStats>[];
      final query = selection.searchQuery.trim().toLowerCase();
      if (query.isEmpty) return allShelves;
      return allShelves.where((s) {
        final nameMatch = s.shelf.name.toLowerCase().contains(query);
        final descMatch = s.shelf.description?.toLowerCase().contains(query) ?? false;
        return nameMatch || descMatch;
      }).toList();
    }, [shelvesSnapshot.data, selection.searchQuery]);

    Future<void> createNewShelf() async {
      final created = await onCreateShelf(context);
      if (created != null && context.mounted) {
        selection.toggle(created.id);
      }
    }

    final selectedIds = selection.selectedIds;
    final selectedCount = selectedIds.length;
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        SheetTitle(
          allowMultiple ? 'Select shelves' : 'Filter by shelf',
          trailing: Row(
            mainAxisSize: .min,
            spacing: AppSpacing.sm,
            children: [
              if (selectedCount > 0)
                Container(
                  padding: const .symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xxs),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: .circular(AppRadius.round),
                  ),
                  child: Text(
                    '$selectedCount',
                    style: theme.typography.emphasized.labelSmall.copyWith(
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
              M3EButton.icon(
                style: .tonal,
                icon: const Icon(M3EIcons.add_rounded, size: AppIconSize.md),
                label: const Text('New shelf'),
                onPressed: createNewShelf,
              ),
            ],
          ),
        ),
        Padding(
          padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
          child: M3ESearchBar(
            controller: selection.searchController,
            focusNode: searchFocusNode,
            hintText: 'Search shelves...',
            leading: const Icon(M3EIcons.search_rounded),
            showClearButton: true,
            margin: 0,
            focusedMargin: 0,
            onChanged: selection.onSearchChanged,
          ),
        ),

        if (allowMultiple && allShelves.length > 1)
          _SelectionToolbar(
            visibleCount: filteredShelves.length,
            totalCount: allShelves.length,
            selectedCount: selectedCount,
            onSelectAll: () => selection.selectAll(allShelves.map((s) => s.shelf.id)),
            onClearAll: selection.clearAll,
          ),

        Flexible(
          child: _ShelvesListContent(
            shelves: filteredShelves,
            selectedIds: selectedIds,
            allowMultiple: allowMultiple,
            isLoading: shelvesSnapshot.isLoading,
            error: shelvesSnapshot.error,
            searchQuery: selection.searchQuery,
            totalShelvesCount: allShelves.length,
            onToggleShelf: selection.toggle,
            onCreateShelf: createNewShelf,
            onClearSearch: selection.clearSearch,
          ),
        ),

        SheetActionBar(
          secondary: allowMultiple
              ? M3EButton(
                  style: .text,
                  size: .md,
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                )
              : M3EButton(
                  style: .text,
                  size: .md,
                  onPressed: () => Navigator.pop(context, selectedCount > 0 ? <String>[] : null),
                  child: Text(selectedCount > 0 ? 'Clear filter' : 'Cancel'),
                ),
          primary: allowMultiple
              ? M3EButton.icon(
                  size: .md,
                  icon: const Icon(M3EIcons.check_rounded, size: AppIconSize.md),
                  label: Text(selectedCount == 0 ? 'Save selection' : 'Save ($selectedCount)'),
                  onPressed: () => Navigator.pop(context, selectedIds.toList()),
                )
              : M3EButton.icon(
                  size: .md,
                  icon: const Icon(M3EIcons.filter_list_rounded, size: AppIconSize.md),
                  label: Text(selectedCount == 0 ? 'Show all fics' : 'Apply filter'),
                  onPressed: () => Navigator.pop(context, selectedIds.toList()),
                ),
        ),
      ],
    );
  }
}

class _ShelfSelection {
  const new({
    required this.selectedIds,
    required this.searchQuery,
    required this.searchController,
    required this.onSearchChanged,
    required this.clearSearch,
    required this.toggle,
    required this.selectAll,
    required this.clearAll,
  });
  final Set<String> selectedIds;
  final String searchQuery;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback clearSearch;
  final void Function(String id) toggle;
  final void Function(Iterable<String> ids) selectAll;
  final VoidCallback clearAll;
}

_ShelfSelection _useShelfSelection({
  required List<String> initialSelectedShelfIds,
  required bool allowMultiple,
}) {
  final selectedIds = useState<Set<String>>(initialSelectedShelfIds.toSet());
  final searchQuery = useState('');
  final searchController = useTextEditingController();
  final debounceTimer = useRef<Timer?>(null);

  useEffect(() {
    return () => debounceTimer.value?.cancel();
  }, const []);

  return _ShelfSelection(
    selectedIds: selectedIds.value,
    searchQuery: searchQuery.value,
    searchController: searchController,
    onSearchChanged: (value) {
      debounceTimer.value?.cancel();
      if (value.isEmpty) {
        searchQuery.value = '';
      } else {
        debounceTimer.value = Timer(const Duration(milliseconds: 200), () {
          searchQuery.value = value;
        });
      }
    },
    clearSearch: () {
      searchController.clear();
      searchQuery.value = '';
    },
    toggle: (id) {
      AppHaptics.select();
      final newSet = Set<String>.from(selectedIds.value);
      if (newSet.contains(id)) {
        newSet.remove(id);
      } else {
        if (!allowMultiple) newSet.clear();
        newSet.add(id);
      }
      selectedIds.value = newSet;
    },
    selectAll: (ids) {
      AppHaptics.select();
      selectedIds.value = ids.toSet();
    },
    clearAll: () {
      AppHaptics.select();
      selectedIds.value = <String>{};
    },
  );
}

class _SelectionToolbar extends StatelessWidget {
  const new({
    required this.visibleCount,
    required this.totalCount,
    required this.selectedCount,
    required this.onSelectAll,
    required this.onClearAll,
  });
  final int visibleCount;
  final int totalCount;
  final int selectedCount;
  final VoidCallback onSelectAll;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final theme = M3ETheme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xxs),
      child: Row(
        children: [
          Text(
            '$visibleCount of $totalCount shelves',
            style: theme.typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
          ),
          const Spacer(),
          if (selectedCount < totalCount)
            M3EButton(
              style: .text,
              size: .xs,
              onPressed: onSelectAll,
              child: const Text('Select all'),
            ),
          if (selectedCount > 0)
            M3EButton(
              style: .text,
              size: .xs,
              onPressed: onClearAll,
              child: const Text('Clear all'),
            ),
        ],
      ),
    );
  }
}

class _ShelvesListContent extends StatelessWidget {
  const new({
    required this.shelves,
    required this.selectedIds,
    required this.allowMultiple,
    required this.isLoading,
    required this.error,
    required this.searchQuery,
    required this.totalShelvesCount,
    required this.onToggleShelf,
    required this.onCreateShelf,
    required this.onClearSearch,
  });
  final List<ShelfWithStats> shelves;
  final Set<String> selectedIds;
  final bool allowMultiple;
  final bool isLoading;
  final Object? error;
  final String searchQuery;
  final int totalShelvesCount;
  final void Function(String id) onToggleShelf;
  final VoidCallback onCreateShelf;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return AppStateView.error(
        title: "Couldn't load your shelves",
        message: userMessage(error),
        compact: true,
      ).paddingAll(AppSpacing.xl);
    }

    if (isLoading) {
      return const Center(
        child: Padding(padding: .all(AppSpacing.xl), child: M3ELoadingIndicator()),
      );
    }

    if (totalShelvesCount == 0) {
      return AppStateView(
        icon: M3EIcons.shelves,
        title: 'No shelves yet',
        message: 'Create shelves to organize your fics into custom reading lists, favorites, and themes.',
        compact: true,
        action: M3EButton.icon(
          size: .md,
          icon: const Icon(M3EIcons.add_rounded),
          label: const Text('Create first shelf'),
          onPressed: onCreateShelf,
        ),
      ).paddingAll(AppSpacing.xl);
    }

    if (shelves.isEmpty) {
      return AppStateView(
        icon: M3EIcons.search_off_rounded,
        title: 'No matches',
        message: 'No shelves matching "$searchQuery"',
        compact: true,
        action: M3EButton(onPressed: onClearSearch, child: const Text('Clear search')),
      ).paddingAll(AppSpacing.xl);
    }

    final scheme = M3ETheme.of(context).colorScheme;

    return M3EList.scrollable(
      controller: PrimaryScrollController.of(context),
      shrinkWrap: true,
      itemCount: shelves.length,
      color: scheme.surfaceContainerHigh,
      innerRadius: AppRadius.cornerJoin,
      margin: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      semanticLabelBuilder: (index) => shelves[index].shelf.name,
      onTap: (index) => onToggleShelf(shelves[index].shelf.id),
      itemBuilder: (context, index) {
        final shelf = shelves[index].shelf;
        final ficCount = shelves[index].ficCount;
        final id = shelf.id;
        final isSelected = selectedIds.contains(id);
        final count = '$ficCount ${ficCount == 1 ? 'fic' : 'fics'}';
        final description = shelf.description?.trim() ?? '';

        return M3EListItem(
          headline: shelf.name,
          supportingText: description.isEmpty ? count : '$count · $description',
          selected: isSelected,
          leading: ShelfIconTile(icon: shelf.icon, color: shelf.color),
          trailing: allowMultiple
              ? M3ECheckbox(
                  value: isSelected,
                  focusable: false,
                  onChanged: (_) => onToggleShelf(id),
                )
              : M3ERadio<String>(
                  value: id,
                  groupValue: isSelected ? id : null,
                  focusable: false,
                  onChanged: (_) => onToggleShelf(id),
                ),
        );
      },
    );
  }
}
