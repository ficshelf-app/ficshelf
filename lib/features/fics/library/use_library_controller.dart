import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/features/fics/library/data/filter_state.dart';
import 'package:ficshelf/features/fics/library/data/library_query.dart';
import 'package:ficshelf/features/fics/library/hooks/use_fic_pagination.dart';
import 'package:ficshelf/features/fics/library/library_search_focus.dart';
import 'package:ficshelf/features/fics/library/widgets/filter_sheet.dart';
import 'package:ficshelf/features/fics/library/widgets/sort_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/routes/router.gr.dart';
import 'package:ficshelf/core/utils/shelf_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

typedef LibraryControllerState = ({
  PagingController<int, Fic> pagingController,
  ValueNotifier<bool> shouldAnimateItems,
  TextEditingController searchController,
  FocusNode searchFocusNode,
  ScrollController scrollController,
  bool showScrollToTop,
  String activeShelfName,
  String? activeShelfIcon,
  Color? activeShelfColor,
  FilterState activeFilterState,
  VoidCallback onClearSearch,
  ValueChanged<String> onSearchQueryChanged,
  VoidCallback onOpenFilters,
  VoidCallback onOpenSortOptions,
  VoidCallback onOpenShelfFilter,
  VoidCallback onResetFilters,
  VoidCallback onScrollToTop,
  RefreshCallback onRefresh,
});

LibraryRoute _routeFor(LibraryQuery query) => LibraryRoute(
  q: query.q,
  status: query.status,
  ficStatus: query.ficStatus,
  sort: query.sort,
  order: query.order,
  preset: query.preset,
  start: query.start,
  end: query.end,
  rating: query.rating,
  shelf: query.shelf,
  wordsMin: query.wordsMin,
  wordsMax: query.wordsMax,
);

LibraryControllerState useLibraryController({required LibraryQuery query}) {
  final context = useContext();

  final pagination = useFicPagination(
    criteria: query.searchCriteria,
    sortField: query.sortField,
    sortDirection: query.sortDirection,
  );
  final pagingController = pagination.pagingController;
  final shouldAnimateItems = pagination.shouldAnimateItems;

  final searchController = useTextEditingController(text: query.q);
  final searchFocusNode = useFocusNode();
  final scrollController = useScrollController();
  final showScrollToTop = useState(false);

  final currentQuery = useRef(query);
  currentQuery.value = query;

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

  final activeFilterState = useMemoized(() => currentQuery.value.buildFilterState, [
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
      context.router.navigate(_routeFor(currentQuery.value.copyWith(q: () => value)));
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
    final result = await showModalBottomSheet<FilterState>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (sheetContext) => FilterSheet(initialState: currentQuery.value.buildFilterState),
    );

    if (result == null || !context.mounted) return;

    context.router.navigate(
      _routeFor(
        currentQuery.value.copyWith(
          status: () => result.readStatus?.value,
          ficStatus: () => result.ficStatus?.value,
          preset: () => result.datePreset,
          start: () => result.startDate,
          end: () => result.endDate,
          rating: () => result.ratingMin,
          wordsMin: () => result.wordsMin,
          wordsMax: () => result.wordsMax,
        ),
      ),
    );
  }, [context]);

  final onOpenSortOptions = useCallback(() async {
    final queryRef = currentQuery.value;
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (sheetContext) => SortSheet(
        initialField: queryRef.sortField,
        initialAscending: queryRef.sortDirection == 'asc',
        sortOptions: {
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

    context.router.navigate(
      _routeFor(
        currentQuery.value.copyWith(
          sort: () => result['sortField'] as String,
          order: () => result['sortAscending'] as bool ? 'asc' : 'desc',
        ),
      ),
    );
  }, [context]);

  final onOpenShelfFilter = useCallback(() async {
    final result = await showModalBottomSheet<List<String>?>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (sheetContext) => ShelfSelectionSheet(
        initialSelectedShelfIds: currentQuery.value.shelf != null
            ? [currentQuery.value.shelf!]
            : [],
        allowMultiple: false,
      ),
    );

    if (result == null || !context.mounted) return;

    context.router.navigate(
      _routeFor(currentQuery.value.copyWith(shelf: () => result.isEmpty ? null : result.first)),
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
    showScrollToTop: showScrollToTop.value,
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
