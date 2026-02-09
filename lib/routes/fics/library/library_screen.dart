import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/date_filter_sheet.dart';
import 'package:ficshelf/components/custom/custom_input_wrapper.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/fics/library/components/fading_horizontal_scroll_view.dart';
import 'package:ficshelf/routes/fics/library/components/fic_list_item.dart';
import 'package:ficshelf/routes/fics/library/components/fic_list_item_shimmer.dart';
import 'package:ficshelf/routes/fics/library/components/list_indicators.dart';
import 'package:ficshelf/routes/fics/library/components/rating_filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/components/sort_filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/components/status_filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';
import 'package:ficshelf/services/shelf_service.dart';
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
      shelf == null;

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
      [],
    );

    useEffect(() {
      pagingController.refresh();
      return null;
    }, [q, readStatus, ratingMin, startDate, endDate, sortField, sortDirection, shelf]);

    useEffect(() => pagingController.dispose, [pagingController]);

    useEffect(() {
      final sub = db.tableUpdates(.onTable(db.fics)).listen((event) {
        pagingController.refresh();
      });
      return sub.cancel;
    }, []);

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
    final debouncer = useMemoized(() => Debouncer(), []);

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

    final openReadStatusFilter = useCallback(() async {
      final result = await showModalBottomSheet<ReadStatus?>(
        context: context,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (modalContext) => StatusFilterSheet(
          initialValue: .fromValue(readStatus),
          options: {
            "all": "All",
            "unread": "Unread",
            "reading": "Reading",
            "finished": "Finished",
            "abandoned": "Abandoned",
          },
        ),
      );

      if (result == null || !context.mounted) return;

      context.router.navigate(
        LibraryRoute(
          q: q,
          status: result.value == 'all' ? null : result.value,
          sort: sort,
          order: order,
          preset: preset,
          start: start,
          end: end,
          rating: rating,
        ),
      );
    }, [readStatus, q, sort, order, preset, start, end, rating]);

    final openSortOptions = useCallback(() async {
      final result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (context) => SortFilterSheet(
          initialField: sortField,
          initialAscending: sortDirection == 'asc',
          sortOptions: {
            'added_at': 'Added At',
            'finished_at': 'Finished At',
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
        ),
      );
    }, [sortField, sortDirection, q, status, preset, start, end, rating]);

    final openDateFilter = useCallback(() async {
      final result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (context) => DateFilterSheet(
          initialStartDate: startDate,
          initialEndDate: endDate,
          initialPreset: datePreset,
        ),
      );

      if (result == null || !context.mounted) return;

      context.router.navigate(
        LibraryRoute(
          q: q,
          status: status,
          sort: sort,
          order: order,
          preset: result['preset'] as String == 'all' ? null : result['preset'] as String,
          start: result['startDate'] as DateTime?,
          end: result['endDate'] as DateTime?,
          rating: rating,
        ),
      );
    }, [startDate, endDate, datePreset, q, status, sort, order, rating]);

    final openRatingFilter = useCallback(() async {
      final result = await showModalBottomSheet<int?>(
        context: context,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (context) => RatingFilterSheet(initialRating: ratingMin),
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
          rating: result,
          shelf: shelf,
        ),
      );
    }, [rating, q, status, sort, order, preset, start, end, shelf]);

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
        ),
      );
    }, [shelf, q, status, sort, order, preset, start, end, rating]);

    final activeShelfFuture = useMemoized(
      () => shelf != null
          ? getIt<ShelfService>().watchShelves().get().then(
              (list) => list.firstWhere((s) => s.id == shelf),
            )
          : Future<Shelf?>.value(null),
      [shelf],
    );

    final activeShelfSnapshot = useFuture(activeShelfFuture);
    final activeShelfName = activeShelfSnapshot.data?.name ?? 'Shelves';
    final activeShelfIcon = activeShelfSnapshot.data?.icon;
    final activeShelfColor = ShelfColors.parseColor(activeShelfSnapshot.data?.color);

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
                expandedHeight: kToolbarHeight * 2.8 - 4,
                bottom: PreferredSize(
                  preferredSize: const .fromHeight(kToolbarHeight * 2 - 4),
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
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: FadingHorizontalScrollView(
                                child: Row(
                                  spacing: 6,
                                  children: AnimateList(
                                    interval: 50.ms,
                                    effects: [
                                      const FadeEffect(),
                                      const SlideEffect(
                                        begin: Offset(0.2, 0),
                                        curve: Curves.easeOut,
                                      ),
                                    ],
                                    children: [
                                      Container(
                                            decoration: BoxDecoration(
                                              borderRadius: .circular(8),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: context.primary.withValues(
                                                    alpha: shelf != null ? 0.2 : 0.4,
                                                  ),
                                                  blurRadius: 8,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            child: ActionChip(
                                              padding: const .symmetric(horizontal: 8, vertical: 4),
                                              materialTapTargetSize: .shrinkWrap,
                                              backgroundColor: shelf != null
                                                  ? activeShelfColor?.withValues(alpha: 0.15)
                                                  : context.colorScheme.tertiaryContainer,
                                              side: shelf != null
                                                  ? BorderSide(
                                                      color:
                                                          activeShelfColor?.withValues(
                                                            alpha: 0.5,
                                                          ) ??
                                                          Colors.transparent,
                                                      width: 1,
                                                    )
                                                  : BorderSide(
                                                      color: context.colorScheme.tertiary
                                                          .withValues(alpha: 0.5),
                                                      width: 1,
                                                    ),
                                              avatar: shelf != null
                                                  ? Icon(
                                                      ShelfIcons.getIcon(activeShelfIcon),
                                                      size: 14,
                                                      color: activeShelfColor,
                                                    )
                                                  : Icon(
                                                      Icons.shelves,
                                                      size: 14,
                                                      color:
                                                          context.colorScheme.onTertiaryContainer,
                                                    ),
                                              label: Text(
                                                activeShelfName,
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: shelf != null
                                                      ? activeShelfColor
                                                      : context.colorScheme.onTertiaryContainer,
                                                  fontWeight: .w600,
                                                ),
                                                overflow: .visible,
                                              ),
                                              onPressed: openShelfFilter,
                                            ),
                                          )
                                          .animate(target: shelf != null ? 1 : 0)
                                          .tint(color: context.primary.withAlpha(50))
                                          .shake(hz: 3, rotation: 0.01),
                                      Container(
                                            decoration: BoxDecoration(
                                              borderRadius: .circular(8),
                                              boxShadow: status != null
                                                  ? [
                                                      BoxShadow(
                                                        color: context.primary.withValues(
                                                          alpha: 0.2,
                                                        ),
                                                        blurRadius: 8,
                                                        offset: const Offset(0, 2),
                                                      ),
                                                    ]
                                                  : null,
                                            ),
                                            child: ActionChip(
                                              padding: const .symmetric(horizontal: 8, vertical: 4),
                                              materialTapTargetSize: .shrinkWrap,
                                              avatar: const Icon(
                                                Icons.check_circle_outline,
                                                size: 14,
                                              ),
                                              label: Text(
                                                ReadStatus.fromValue(status).label,
                                                style: const TextStyle(fontSize: 12),
                                                overflow: .visible,
                                              ),
                                              onPressed: openReadStatusFilter,
                                            ),
                                          )
                                          .animate(target: status != null ? 1 : 0)
                                          .tint(color: context.primary.withAlpha(50))
                                          .shake(hz: 3, rotation: 0.01),
                                      Container(
                                            decoration: BoxDecoration(
                                              borderRadius: .circular(8),
                                              boxShadow: datePreset != 'all'
                                                  ? [
                                                      BoxShadow(
                                                        color: context.primary.withValues(
                                                          alpha: 0.2,
                                                        ),
                                                        blurRadius: 8,
                                                        offset: const Offset(0, 2),
                                                      ),
                                                    ]
                                                  : null,
                                            ),
                                            child: ActionChip(
                                              padding: const .symmetric(horizontal: 8, vertical: 4),
                                              materialTapTargetSize: .shrinkWrap,
                                              avatar: const Icon(
                                                Icons.calendar_today_outlined,
                                                size: 14,
                                              ),
                                              label: Text(
                                                dateFilterLabel,
                                                style: const TextStyle(fontSize: 12),
                                                overflow: .visible,
                                              ),
                                              onPressed: openDateFilter,
                                            ),
                                          )
                                          .animate(target: datePreset != 'all' ? 1 : 0)
                                          .tint(color: context.primary.withAlpha(50))
                                          .shake(hz: 3, rotation: 0.01),
                                      Container(
                                            decoration: BoxDecoration(
                                              borderRadius: .circular(8),
                                              boxShadow: ratingMin > 0
                                                  ? [
                                                      BoxShadow(
                                                        color: context.primary.withValues(
                                                          alpha: 0.2,
                                                        ),
                                                        blurRadius: 8,
                                                        offset: const Offset(0, 2),
                                                      ),
                                                    ]
                                                  : null,
                                            ),
                                            child: ActionChip(
                                              padding: const .symmetric(horizontal: 8, vertical: 4),
                                              materialTapTargetSize: .shrinkWrap,
                                              avatar: const Icon(Icons.star_outline, size: 14),
                                              label: Text(
                                                ratingMin > 0
                                                    ? 'Rating: ${ratingMin / 2}+'
                                                    : 'Rating',
                                                style: const TextStyle(fontSize: 12),
                                                overflow: .visible,
                                              ),
                                              onPressed: openRatingFilter,
                                            ),
                                          )
                                          .animate(target: ratingMin > 0 ? 1 : 0)
                                          .tint(color: context.primary.withAlpha(50))
                                          .shake(hz: 3, rotation: 0.01),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ActionChip(
                              materialTapTargetSize: .shrinkWrap,
                              avatar: const Icon(Icons.sort, size: 14),
                              label: const SizedBox.shrink(),
                              padding: .zero,
                              labelPadding: .zero,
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
                      final child = FicListItem(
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
                    firstPageErrorIndicatorBuilder: (context) => FicListErrorIndicator(
                      error: pagingController.error.toString(),
                      onRetry: resetAllFilters,
                    ),
                    newPageErrorIndicatorBuilder: (context) => FicListErrorIndicator(
                      error: pagingController.error.toString(),
                      onRetry: resetAllFilters,
                    ),
                    noItemsFoundIndicatorBuilder: (context) {
                      if (!isDefault) {
                        return FicListNoResultsIndicator(onClearFilters: resetAllFilters);
                      }
                      return const FicListEmptyLibraryIndicator();
                    },
                    firstPageProgressIndicatorBuilder: (context) => nil,
                    newPageProgressIndicatorBuilder: (context) =>
                        const FicListItemShimmer(last: true),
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
            child: GestureDetector(
              onTap: () {
                scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                );
              },
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: context.surface,
                  borderRadius: .circular(24),
                  border: Border.all(color: context.outlineVariant.withValues(alpha: 0.5)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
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
                          color: context.primary.withValues(alpha: 0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(Icons.keyboard_arrow_up_rounded, color: context.onPrimary),
                  ),
                ),
              ),
            ).paddingOnly(bottom: kIsDesktop ? 76 : 102, right: 16),
          ),
        ),
        floatingActionButtonLocation: .endFloat,
      ),
    );
  }
}
