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
      AppHaptics.select();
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
      AppHaptics.select();
      selectedIds.value = allShelves.map((s) => s.shelf.id).toSet();
    }

    void clearAll() {
      AppHaptics.select();
      selectedIds.value = <String>{};
    }

    Future<void> createNewShelf() async {
      final created = await onCreateShelf(context);
      if (created != null && context.mounted) {
        toggleShelf(created.id);
      }
    }

    final selectedCount = selectedIds.value.length;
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

        if (allowMultiple && allShelves.length > 1)
          Padding(
            padding: const .symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xxs),
            child: Row(
              children: [
                Text(
                  '${filteredShelves.length} of ${allShelves.length} shelves',
                  style: typeScale.bodySmall.copyWith(color: scheme.onSurfaceVariant),
                ),
                const Spacer(),
                if (selectedCount < allShelves.length)
                  M3EButton(
                    style: .text,
                    size: .xs,
                    onPressed: selectAll,
                    child: const Text('Select all'),
                  ),
                if (selectedCount > 0)
                  M3EButton(
                    style: .text,
                    size: .xs,
                    onPressed: clearAll,
                    child: const Text('Clear all'),
                  ),
              ],
            ),
          ),

        Flexible(
          child: _ShelvesListContent(
            shelves: filteredShelves,
            selectedIds: selectedIds.value,
            allowMultiple: allowMultiple,
            isLoading: shelvesSnapshot.isLoading,
            error: shelvesSnapshot.error,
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
                  onPressed: () => Navigator.pop(context, selectedIds.value.toList()),
                )
              : M3EButton.icon(
                  size: .md,
                  icon: const Icon(M3EIcons.filter_list_rounded, size: AppIconSize.md),
                  label: Text(selectedCount == 0 ? 'Show all fics' : 'Apply filter'),
                  onPressed: () => Navigator.pop(context, selectedIds.value.toList()),
                ),
        ),
      ],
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
