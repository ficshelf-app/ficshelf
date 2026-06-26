import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/database/database.dart';

import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/fics/library/components/library_item.dart';
import 'package:ficshelf/routes/fics/library/components/library_item_shimmer.dart';
import 'package:ficshelf/routes/fics/library/components/library_indicators.dart';
import 'package:ficshelf/routes/fics/library/components/sort_sheet.dart';
import 'package:ficshelf/routes/fics/library/components/filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/components/library_filter_bar.dart';
import 'package:ficshelf/routes/fics/library/models/filter_state.dart';
import 'package:ficshelf/routes/fics/library/hooks/use_fic_pagination.dart';
import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';
import 'package:ficshelf/utils/is_web_desktop.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:ficshelf/utils/date_preset.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

// ponytail: shared notifier for tab-tap→search-focus, inline with its listener owner
final librarySearchFocusRequests = ValueNotifier(0);

void requestLibrarySearchFocus() {
  librarySearchFocusRequests.value++;
}

@RoutePage()
class LibraryScreen extends HookWidget {
  final String? q;
  final String? status;
  final String? ficStatus;
  final String? sort;
  final String? order;
  final String? preset;
  final DateTime? start;
  final DateTime? end;
  final int? rating;
  final String? shelf;
  final int? wordsMin;
  final int? wordsMax;

  const LibraryScreen({
    super.key,
    @QueryParam('q') this.q,
    @QueryParam('status') this.status,
    @QueryParam('ficStatus') this.ficStatus,
    @QueryParam('sort') this.sort,
    @QueryParam('order') this.order,
    @QueryParam('preset') this.preset,
    @QueryParam('start') this.start,
    @QueryParam('end') this.end,
    @QueryParam('rating') this.rating,
    @QueryParam('shelf') this.shelf,
    @QueryParam('wMin') this.wordsMin,
    @QueryParam('wMax') this.wordsMax,
  });

  bool get isDefault =>
      q == null &&
      status == null &&
      ficStatus == null &&
      sort == null &&
      order == null &&
      preset == null &&
      start == null &&
      end == null &&
      rating == null &&
      shelf == null &&
      wordsMin == null &&
      wordsMax == null;

  String get readStatus => status ?? 'all';
  String get sortField => sort ?? 'added_at';
  String get sortDirection => order ?? 'desc';

  String get datePreset => preset ?? 'all';
  DateTime get startDate => start ?? startDateForPreset(datePreset);
  DateTime get endDate => end ?? endDateForPreset(datePreset);

  int get ratingMin => rating ?? 0;

  @override
  Widget build(BuildContext context) {
    final currentCriteria = SearchCriteria(
      query: q,
      readStatus: readStatus,
      ficStatus: ficStatus,
      ratingMin: ratingMin,
      addedAtFrom: startDate,
      addedAtTo: endDate,
      shelfId: shelf,
      wordsMin: wordsMin,
      wordsMax: wordsMax,
    );

    final pagination = useFicPagination(
      criteria: currentCriteria,
      sortField: sortField,
      sortDirection: sortDirection,
    );
    final pagingController = pagination.pagingController;
    final shouldAnimateItems = pagination.shouldAnimateItems;

    final searchController = useTextEditingController(text: q);
    final searchFocusNode = useFocusNode();
    final scrollController = useScrollController();
    final showScrollToTop = useState(false);

    useEffect(() {
      searchController.text = q ?? "";
      return null;
    }, [q]);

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
    }, [scrollController]);

    final resetAllFilters = useCallback(() {
      searchController.clear();
      context.router.navigate(LibraryRoute());
    });

    final activeFilterState = useMemoized(
      () => FilterState.initial(
        status: status,
        ficStatus: ficStatus,
        rating: rating,
        preset: preset,
        start: start,
        end: end,
        wMin: wordsMin,
        wMax: wordsMax,
      ),
      [status, ficStatus, rating, preset, start, end, wordsMin, wordsMax],
    );

    final openFilters = useCallback(() async {
      final result = await showModalBottomSheet<FilterState>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (context) => FilterSheet(initialState: activeFilterState),
      );

      if (result == null || !context.mounted) return;

      context.router.navigate(
        LibraryRoute(
          q: q,
          status: result.readStatus?.value,
          ficStatus: result.ficStatus?.value,
          sort: sort,
          order: order,
          preset: result.datePreset,
          start: result.startDate,
          end: result.endDate,
          rating: result.ratingMin,
          shelf: shelf,
          wordsMin: result.wordsMin,
          wordsMax: result.wordsMax,
        ),
      );
    }, [activeFilterState, q, sort, order, shelf]);

    final openSortOptions = useCallback(
      () async {
        final result = await showModalBottomSheet<Map<String, dynamic>>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          useRootNavigator: true,
          builder: (context) => SortSheet(
            initialField: sortField,
            initialAscending: sortDirection == 'asc',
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
          LibraryRoute(
            q: q,
            status: status,
            ficStatus: ficStatus,
            sort: result['sortField'] as String,
            order: result['sortAscending'] as bool ? 'asc' : 'desc',
            preset: preset,
            start: start,
            end: end,
            rating: rating,
            shelf: shelf,
            wordsMin: wordsMin,
            wordsMax: wordsMax,
          ),
        );
      },
      [
        sortField,
        sortDirection,
        q,
        status,
        ficStatus,
        preset,
        start,
        end,
        rating,
        shelf,
        wordsMin,
        wordsMax,
      ],
    );

    final openShelfFilter = useCallback(() async {
      final result = await showModalBottomSheet<List<String>?>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (context) => ShelfSelectionSheet(
          initialSelectedShelfIds: shelf != null ? [shelf!] : [],
          allowMultiple: false,
        ),
      );

      if (result == null || !context.mounted) return;

      context.router.navigate(
        LibraryRoute(
          q: q,
          status: status,
          ficStatus: ficStatus,
          sort: sort,
          order: order,
          preset: preset,
          start: start,
          end: end,
          rating: rating,
          shelf: result.isEmpty ? null : result.first,
          wordsMin: wordsMin,
          wordsMax: wordsMax,
        ),
      );
    }, [shelf, q, status, sort, order, preset, start, end, rating, wordsMin, wordsMax]);

    final shelvesDao = getIt<ShelvesDao>();
    final activeShelfFuture = useMemoized(
      () => shelf == null ? null : shelvesDao.getShelfById(shelf!).watchSingleOrNull(),
      [shelf, shelvesDao],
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

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (searchFocusNode.hasFocus) {
          searchFocusNode.unfocus();
        }
      },
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: () async {
            pagingController.refresh();
          },
          child: CustomScrollView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                automaticallyImplyLeading: false,
                pinned: true,
                floating: true,
                title: const Text("Library"),
                expandedHeight: 144,
                bottom: PreferredSize(
                  preferredSize: const .fromHeight(98),
                  child: LibraryFilterBar(
                    q: q,
                    status: status,
                    sort: sort,
                    order: order,
                    preset: preset,
                    start: start,
                    end: end,
                    rating: rating,
                    shelf: shelf,
                    wordsMin: wordsMin,
                    wordsMax: wordsMax,
                    searchFocusNode: searchFocusNode,
                    searchController: searchController,
                    activeShelfColor: activeShelfColor,
                    activeShelfIcon: activeShelfIcon,
                    activeShelfName: activeShelfName,
                    activeFilterState: activeFilterState,
                    isDefault: isDefault,
                    openShelfFilter: openShelfFilter,
                    openFilters: openFilters,
                    openSortOptions: openSortOptions,
                    resetAllFilters: resetAllFilters,
                  ),
                ),
              ),
              PagingListener(
                controller: pagingController,
                builder: (context, state, fetchNextPage) => PagedSliverList<int, Fic>(
                  state: state,
                  fetchNextPage: fetchNextPage,
                  builderDelegate: PagedChildBuilderDelegate<Fic>(
                    itemBuilder: (context, item, index) {
                      final child = LibraryItem(
                        fic: item,
                        first: index == 0,
                        last: index == pagingController.items!.length - 1,
                      );

                      // Only animate if enabled (initial load) and within the first few items
                      if (!shouldAnimateItems.value) return child;

                      return child
                          .animate(key: ValueKey(item.id))
                          .fadeIn(duration: 400.ms, delay: (index % 10 * 50).ms)
                          .slideY(
                            begin: 0.1,
                            duration: 400.ms,
                            delay: (index % 10 * 50).ms,
                            curve: Curves.easeOut,
                          );
                    },
                    firstPageErrorIndicatorBuilder: (context) => LibraryErrorIndicator(
                      error: pagingController.error.toString(),
                      onRetry: resetAllFilters,
                    ),
                    newPageErrorIndicatorBuilder: (context) => LibraryErrorIndicator(
                      error: pagingController.error.toString(),
                      onRetry: resetAllFilters,
                    ),
                    noItemsFoundIndicatorBuilder: (context) {
                      if (!isDefault) {
                        return LibraryNoResultsIndicator(onClearFilters: resetAllFilters);
                      }
                      return const LibraryEmptyIndicator();
                    },
                    noMoreItemsIndicatorBuilder: (context) => const SizedBox(height: 120),
                    firstPageProgressIndicatorBuilder: (context) => nil,
                    newPageProgressIndicatorBuilder: (context) =>
                        const LibraryItemShimmer(last: true),
                  ),
                ),
              ),
            ],
          ),
        ),
        floatingActionButton: AnimatedSlide(
          duration: const Duration(milliseconds: 300),
          offset: showScrollToTop.value ? Offset.zero : const Offset(0, 0.5),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 300),
            opacity: showScrollToTop.value ? 1 : 0,
            child:
                Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: context.surface,
                        borderRadius: .circular(24),
                        border: Border.all(color: context.outlineVariant.alphaPercent(50)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.alphaPercent(10),
                            blurRadius: 16,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: context.primary,
                          borderRadius: .circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: context.primary.alphaPercent(40),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(Icons.keyboard_arrow_up_rounded, color: context.onPrimary),
                      ).toCenter(),
                    )
                    .onTap(() {
                      scrollController.animateTo(
                        0,
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                      );
                    })
                    .paddingOnly(bottom: kIsWebDesktop ? 76 : 102, right: 16),
          ),
        ),
        floatingActionButtonLocation: .endFloat,
      ),
    );
  }
}
