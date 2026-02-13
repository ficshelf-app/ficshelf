import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/fics/library/components/library_item.dart';
import 'package:ficshelf/routes/fics/library/components/library_item_shimmer.dart';
import 'package:ficshelf/routes/fics/library/components/library_indicators.dart';
import 'package:ficshelf/routes/fics/library/components/sort_sheet.dart';
import 'package:ficshelf/routes/fics/library/components/filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/models/filter_state.dart';
import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';
import 'package:ficshelf/utils/convert_extension.dart';
import 'package:ficshelf/utils/shelf_icons.dart';
import 'package:ficshelf/utils/shelf_colors.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:ficshelf/utils/date_preset.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/is_desktop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:intl/intl.dart';

@RoutePage()
class LibraryScreen extends HookWidget {
  final String? q;
  final String? status;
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
  String get dateFilterLabel => datePreset != 'custom'
      ? labelForPreset(datePreset)
      : '${DateFormat("MM/dd/yy").format(startDate)} - ${DateFormat("MM/dd/yy").format(endDate)}';

  int get ratingMin => rating ?? 0;

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final errorReporter = getIt<ErrorReporter>();

    final currentCriteria = SearchCriteria(
      query: q,
      readStatus: readStatus,
      ratingMin: ratingMin,
      addedAtFrom: startDate,
      addedAtTo: endDate,
      shelfId: shelf,
      wordsMin: wordsMin,
      wordsMax: wordsMax,
    );

    final savedSearchCriteria = useRef(currentCriteria);
    savedSearchCriteria.value = currentCriteria;

    final savedSortField = useRef(sortField);
    savedSortField.value = sortField;

    final savedSortDirection = useRef(sortDirection);
    savedSortDirection.value = sortDirection;

    final pagingController = useMemoized(
      () => PagingController<int, Fic>(
        getNextPageKey: (state) => state.lastPageIsEmpty ? null : state.nextIntPageKey,
        fetchPage: (int pageKey) {
          try {
            return db
                .searchFics(
                  criteria: savedSearchCriteria.value,
                  sortField: savedSortField.value,
                  sortDirection: savedSortDirection.value,
                  pageKey: pageKey,
                  pageSize: 20,
                )
                .get();
          } catch (e, stackTrace) {
            errorReporter.log(e, stackTrace);
            rethrow;
          }
        },
      ),
    );

    final debouncer = useMemoized(() => Debouncer(), []);

    useEffect(
      () {
        debouncer.debounce(
          duration: const Duration(milliseconds: 150),
          onDebounce: () {
            debugPrint("Refreshing fics due to param change");
            pagingController.refresh();
          },
        );
        return null;
      },
      [
        q,
        readStatus,
        ratingMin,
        startDate,
        endDate,
        sortField,
        sortDirection,
        shelf,
        wordsMin,
        wordsMax,
      ],
    );

    useEffect(() => pagingController.dispose, [pagingController]);

    useEffect(() {
      final sub = db.tableUpdates(.onTable(db.fics)).listen((event) {
        debouncer.debounce(
          duration: const Duration(milliseconds: 150),
          onDebounce: () {
            debugPrint("Refreshing fics due to fic table update");
            pagingController.refresh();
          },
        );
      });
      return sub.cancel;
    });

    useEffect(() {
      final sub = db.tableUpdates(.onTable(db.ficShelves)).listen((event) {
        debouncer.debounce(
          duration: const Duration(milliseconds: 150),
          onDebounce: () {
            debugPrint("Refreshing fics due to fic_shelves table update");
            pagingController.refresh();
          },
        );
      });
      return sub.cancel;
    });

    final shouldAnimateItems = useState(true);

    useEffect(() {
      Timer? disableTimer;
      void listener() {
        if (pagingController.value.status == .loadingFirstPage) {
          disableTimer?.cancel();
          disableTimer = null;
          shouldAnimateItems.value = true;
        } else if (pagingController.items?.isNotEmpty == true && shouldAnimateItems.value) {
          disableTimer ??= Timer(const Duration(seconds: 1), () {
            disableTimer = null;
            if (context.mounted) shouldAnimateItems.value = false;
          });
        }
      }

      pagingController.addListener(listener);
      return () {
        pagingController.removeListener(listener);
        disableTimer?.cancel();
      };
    }, [pagingController]);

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
        rating: rating,
        preset: preset,
        start: start,
        end: end,
        wMin: wordsMin,
        wMax: wordsMax,
      ),
      [status, rating, preset, start, end, wordsMin, wordsMax],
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

    final openSortOptions = useCallback(() async {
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
          sort: result['sortField'] as String,
          order: result['sortAscending'] as bool ? 'asc' : 'desc',
          preset: preset,
          start: start,
          end: end,
          rating: rating,
          wordsMin: wordsMin,
          wordsMax: wordsMax,
        ),
      );
    }, [sortField, sortDirection, q, status, preset, start, end, rating, wordsMin, wordsMax]);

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
      () => shelf?.convert((id) => shelvesDao.getShelfById(id).watchSingleOrNull()),
      [shelf],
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
                  child: Container(
                    padding: const .only(left: 8, right: 8, bottom: 8),
                    child: Column(
                      mainAxisSize: .min,
                      crossAxisAlignment: .stretch,
                      spacing: 8,
                      children: [
                        CustomInputWrapper(
                          focusNode: searchFocusNode,
                          child: TextField(
                            controller: searchController,
                            focusNode: searchFocusNode,
                            style: context.bodyMedium,
                            decoration: InputDecoration(
                              hintText: 'Search your library...',
                              prefixIcon: const Icon(Icons.search, size: 20),
                              suffixIcon: q != null && q!.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear, size: 20),
                                      onPressed: () {
                                        searchController.clear();
                                        context.router.navigate(LibraryRoute());
                                        searchFocusNode.unfocus();
                                      },
                                    )
                                  : null,
                              isDense: true,
                              fillColor: context.surfaceContainerLow,
                              enabledBorder: OutlineInputBorder(
                                borderRadius: .circular(12),
                                borderSide: .none,
                              ),
                            ),
                            onTapOutside: (_) => searchFocusNode.unfocus(),
                            onChanged: (value) {
                              debouncer.debounce(
                                duration: const Duration(milliseconds: 500),
                                onDebounce: () => context.router.navigate(
                                  LibraryRoute(
                                    q: value,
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
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Row(
                          children: [
                            Row(
                              spacing: 6,
                              children: AnimateList(
                                interval: 50.ms,
                                effects: [
                                  const FadeEffect(),
                                  const SlideEffect(begin: Offset(0.2, 0), curve: Curves.easeOut),
                                ],
                                children: [
                                  ActionChip(
                                        padding: const .symmetric(horizontal: 8, vertical: 4),
                                        materialTapTargetSize: .shrinkWrap,
                                        backgroundColor: shelf != null
                                            ? activeShelfColor?.alphaPercent(15)
                                            : null,
                                        side: shelf != null
                                            ? BorderSide(
                                                color:
                                                    activeShelfColor?.alphaPercent(50) ??
                                                    Colors.transparent,
                                                width: 1,
                                              )
                                            : null,
                                        avatar: shelf != null
                                            ? Icon(
                                                ShelfIcons.getIcon(activeShelfIcon),
                                                size: 14,
                                                color: activeShelfColor,
                                              )
                                            : const Icon(Icons.shelves, size: 14),
                                        label: Text(
                                          activeShelfName,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: shelf != null ? activeShelfColor : null,
                                          ),
                                          overflow: .visible,
                                        ),
                                        onPressed: openShelfFilter,
                                      )
                                      .animate(target: shelf != null ? 1 : 0)
                                      .shake(hz: 3, rotation: 0.01),
                                  Badge(
                                    isLabelVisible: activeFilterState.isActive,
                                    label: Text(activeFilterState.activeCount.toString()),
                                    child: ActionChip(
                                      padding: const .symmetric(horizontal: 8, vertical: 4),
                                      materialTapTargetSize: .shrinkWrap,
                                      avatar: Icon(
                                        activeFilterState.isActive
                                            ? Icons.filter_alt
                                            : Icons.filter_alt_outlined,
                                        size: 14,
                                        color: activeFilterState.isActive ? context.primary : null,
                                      ),
                                      label: Text(
                                        'Filters',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: activeFilterState.isActive
                                              ? context.primary
                                              : null,
                                          fontWeight: activeFilterState.isActive ? .w600 : null,
                                          overflow: .visible,
                                        ),
                                      ),
                                      onPressed: openFilters,
                                    ),
                                  ),
                                ],
                              ),
                            ).expanded(),
                            const SizedBox(width: 8),
                            ActionChip(
                              materialTapTargetSize: .shrinkWrap,
                              avatar: const Icon(Icons.sort, size: 14),
                              label: const Text(
                                'Sort',
                                style: TextStyle(fontSize: 12, overflow: .visible),
                              ),
                              padding: const .symmetric(horizontal: 8, vertical: 4),
                              onPressed: openSortOptions,
                            ),
                            if (!isDefault) ...[
                              const SizedBox(width: 4),
                              ActionChip(
                                    materialTapTargetSize: .shrinkWrap,
                                    avatar: const Icon(Icons.filter_alt_off_outlined, size: 14),
                                    label: const SizedBox.shrink(),
                                    padding: .zero,
                                    labelPadding: .zero,
                                    onPressed: resetAllFilters,
                                  )
                                  .animate()
                                  .scale(duration: 400.ms, curve: Curves.easeOutBack)
                                  .fadeIn(),
                            ],
                          ],
                        ),
                      ],
                    ),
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
                      child: Center(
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
                        ),
                      ),
                    )
                    .onTap(() {
                      scrollController.animateTo(
                        0,
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeInOut,
                      );
                    })
                    .paddingOnly(bottom: kIsDesktop ? 76 : 102, right: 16),
          ),
        ),
        floatingActionButtonLocation: .endFloat,
      ),
    );
  }
}
