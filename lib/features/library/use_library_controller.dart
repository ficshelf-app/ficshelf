import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:ficshelf/features/library/data/library_query.dart';
import 'package:ficshelf/features/library/data/search_criteria.dart';
import 'package:ficshelf/features/library/hooks/use_fic_pagination.dart';
import 'package:ficshelf/features/library/library_memory.dart';
import 'package:ficshelf/features/library/library_search_focus.dart';
import 'package:ficshelf/features/library/widgets/filter_sheet.dart';
import 'package:ficshelf/features/library/widgets/sort_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_ui/material_ui.dart';

typedef LibraryControllerState = ({
  PagingController<int, Fic> pagingController,
  ValueNotifier<bool> shouldAnimateItems,
  TextEditingController searchController,
  FocusNode searchFocusNode,
  ScrollController scrollController,
  ValueNotifier<bool> showScrollToTop,
  String activeShelfName,
  String? activeShelfIcon,
  Color? activeShelfColor,
  SearchCriteria activeFilterState,
  VoidCallback onClearSearch,
  ValueChanged<String> onSearchQueryChanged,
  VoidCallback onOpenFilters,
  VoidCallback onOpenSortOptions,
  VoidCallback onOpenShelfFilter,
  VoidCallback onResetFilters,
  VoidCallback onScrollToTop,
  RefreshCallback onRefresh,
});

LibraryControllerState useLibraryController({required LibraryQuery query}) {
  final context = useContext();

  final restored = useMemoized(() => libraryMemory.snapshotFor(query));

  final pagination = useFicPagination(
    initialState: restored?.paging,
    criteria: query.searchCriteria,
    sortField: query.sortField,
    sortDirection: query.sortDirection,
  );
  final pagingController = pagination.pagingController;
  final shouldAnimateItems = pagination.shouldAnimateItems;

  final searchController = useTextEditingController(text: query.q);
  final searchFocusNode = useFocusNode();
  final scrollController = useScrollController(initialScrollOffset: restored?.scrollOffset ?? 0);
  final showScrollToTop = useValueNotifier(false);

  final currentQuery = useRef(query);
  currentQuery.value = query;
  libraryMemory.query = query;

  useEffect(() {
    void listener() => libraryMemory.paging = pagingController.value;
    pagingController.addListener(listener);
    return () => pagingController.removeListener(listener);
  }, [pagingController]);

  useEffect(() {
    final synced = query.q ?? '';
    if (searchController.text == synced) return null;
    searchController.value = TextEditingValue(
      text: synced,
      selection: TextSelection.collapsed(offset: synced.length),
    );
    return null;
  }, [query.q, searchController]);

  useEffect(() {
    void listener() {
      searchFocusNode.requestFocus();
    }

    librarySearchFocusRequests.addListener(listener);
    return () => librarySearchFocusRequests.removeListener(listener);
  }, [searchFocusNode]);

  useEffect(() {
    void listener() {
      if (scrollController.hasClients) {
        libraryMemory.scrollOffset = scrollController.offset;
        // Cancel animations if the user starts scrolling
        if (scrollController.position.userScrollDirection != .idle && shouldAnimateItems.value) {
          shouldAnimateItems.value = false;
        }

        final isScrollingUp = scrollController.position.userScrollDirection == .forward;
        final isAboveThreshold = scrollController.offset > 200;
        showScrollToTop.value = isScrollingUp && isAboveThreshold;
      }
    }

    scrollController.addListener(listener);
    return () => scrollController.removeListener(listener);
  }, [scrollController, shouldAnimateItems]);

  final activeFilterState = useMemoized(() => currentQuery.value.searchCriteria, [
    query.status,
    query.ficStatus,
    query.rating,
    query.preset,
    query.start,
    query.end,
    query.wordsMin,
    query.wordsMax,
  ]);

  final shelvesDao = getIt<ShelvesDao>();
  final activeShelfFuture = useMemoized(
    () => currentQuery.value.shelf == null
        ? null
        : shelvesDao.getShelfById(currentQuery.value.shelf!).watchSingleOrNull(),
    [currentQuery.value.shelf, shelvesDao],
  );
  final activeShelfSnapshot = useStream(activeShelfFuture);
  final activeShelfName = useMemoized(
    () => activeShelfSnapshot.connectionState == .none
        ? 'Shelves'
        : activeShelfSnapshot.data?.name ?? 'Shelves',
    [activeShelfSnapshot],
  );
  final activeShelfIcon = useMemoized(
    () => activeShelfSnapshot.connectionState == .none ? null : activeShelfSnapshot.data?.icon,
    [activeShelfSnapshot],
  );
  final activeShelfColor = useMemoized(
    () => activeShelfSnapshot.connectionState == .none
        ? Colors.transparent
        : ShelfColors.parseColor(activeShelfSnapshot.data?.color),
    [activeShelfSnapshot],
  );

  final searchDebounce = useRef<Timer?>(null);
  useEffect(
    () =>
        () => searchDebounce.value?.cancel(),
    [],
  );

  final onSearchQueryChanged = useCallback((String value) {
    searchDebounce.value?.cancel();
    searchDebounce.value = Timer(const Duration(milliseconds: 500), () {
      if (!context.mounted) return;
      context.router.navigate(currentQuery.value.copyWith(q: () => value).toRoute());
    });
  }, [context]);

  final onClearSearch = useCallback(() {
    searchController.clear();
    context.router.navigate(LibraryRoute());
    searchFocusNode.unfocus();
  }, [context, searchController, searchFocusNode]);

  final onResetFilters = useCallback(() {
    searchController.clear();
    context.router.navigate(LibraryRoute());
  }, [context, searchController]);

  final onOpenFilters = useCallback(() async {
    final result = await showM3EModalBottomSheet<SearchCriteria>(
      context: context,
      builder: (sheetContext) => FilterSheet(initialCriteria: currentQuery.value.searchCriteria),
    );

    if (result == null || !context.mounted) return;

    unawaited(context.router.navigate(currentQuery.value.withCriteria(result).toRoute()));
  }, [context]);

  final onOpenSortOptions = useCallback(() async {
    final queryRef = currentQuery.value;
    final result = await showM3EModalBottomSheet<SortResult>(
      context: context,
      builder: (sheetContext) => SortSheet(
        initialField: queryRef.sortField,
        initialAscending: queryRef.sortDirection == 'asc',
        sortOptions: const {
          'added_at': 'Date Added',
          'finished_at': 'Date Finished',
          'title': 'Title',
          'author': 'Author',
          'words': 'Word Count',
          'rating': 'Rating',
        },
      ),
    );

    if (result == null || !context.mounted) return;

    final (:sortField, :sortAscending) = result;

    unawaited(
      context.router.navigate(
        currentQuery.value
            .copyWith(sort: () => sortField, order: () => sortAscending ? 'asc' : 'desc')
            .toRoute(),
      ),
    );
  }, [context]);

  final onOpenShelfFilter = useCallback(() async {
    final result = await showM3EModalBottomSheet<List<String>?>(
      context: context,
      builder: (sheetContext) => ShelfSelectionSheet(
        initialSelectedShelfIds: currentQuery.value.shelf != null
            ? [currentQuery.value.shelf!]
            : [],
        allowMultiple: false,
      ),
    );

    if (result == null || !context.mounted) return;

    unawaited(
      context.router.navigate(
        currentQuery.value.copyWith(shelf: () => result.isEmpty ? null : result.first).toRoute(),
      ),
    );
  }, [context]);

  final onScrollToTop = useCallback(() {
    scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }, [scrollController]);

  final onRefresh = useCallback(() async {
    pagingController.refresh();
  }, [pagingController]);

  return (
    pagingController: pagingController,
    shouldAnimateItems: shouldAnimateItems,
    searchController: searchController,
    searchFocusNode: searchFocusNode,
    scrollController: scrollController,
    showScrollToTop: showScrollToTop,
    activeShelfName: activeShelfName,
    activeShelfIcon: activeShelfIcon,
    activeShelfColor: activeShelfColor,
    activeFilterState: activeFilterState,
    onClearSearch: onClearSearch,
    onSearchQueryChanged: onSearchQueryChanged,
    onOpenFilters: onOpenFilters,
    onOpenSortOptions: onOpenSortOptions,
    onOpenShelfFilter: onOpenShelfFilter,
    onResetFilters: onResetFilters,
    onScrollToTop: onScrollToTop,
    onRefresh: onRefresh,
  );
}
