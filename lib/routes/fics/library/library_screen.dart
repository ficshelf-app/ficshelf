import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'dart:async';
import 'package:ficshelf/components/date_filter_sheet.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/models/sort_field.dart';
import 'package:ficshelf/routes/fics/library/components/fading_horizontal_scroll_view.dart';
import 'package:ficshelf/routes/fics/library/components/fic_list_item.dart';
import 'package:ficshelf/routes/fics/library/components/fic_list_item_shimmer.dart';
import 'package:ficshelf/routes/fics/library/components/list_indicators.dart';
import 'package:ficshelf/routes/fics/library/components/rating_filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/components/sort_filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/components/status_filter_sheet.dart';
import 'package:ficshelf/routes/fics/library/models/library_filters.dart';
import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/utils/is_desktop.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:intl/intl.dart';

@RoutePage()
class FicLibraryScreen extends HookWidget {
  final String? searchQuery;
  final String? readStatus;
  final String? sortField;
  final String? sortOrder;
  final String? datePreset;
  final String? dateMin;
  final String? dateMax;
  final String? ratingMin;

  const FicLibraryScreen({
    super.key,
    @QueryParam('q') this.searchQuery,
    @QueryParam('status') this.readStatus,
    @QueryParam('sort') this.sortField,
    @QueryParam('order') this.sortOrder,
    @QueryParam('date_preset') this.datePreset,
    @QueryParam('date_min') this.dateMin,
    @QueryParam('date_max') this.dateMax,
    @QueryParam('rating') this.ratingMin,
  });

  @override
  Widget build(BuildContext context) {
    final initialFilters = useMemoized(
      () => LibraryFilters.fromMap({
        if (searchQuery != null) 'q': searchQuery!,
        if (readStatus != null) 'status': readStatus!,
        if (sortField != null) 'sort': sortField!,
        if (sortOrder != null) 'order': sortOrder!,
        if (datePreset != null) 'date_preset': datePreset!,
        if (dateMin != null) 'date_min': dateMin!,
        if (dateMax != null) 'date_max': dateMax!,
        if (ratingMin != null) 'rating': ratingMin!,
      }),
      [searchQuery, readStatus, sortField, sortOrder, datePreset, dateMin, dateMax, ratingMin],
    );

    final filters = useState<LibraryFilters>(initialFilters);

    // Sync state if URL changes (external navigation)
    useEffect(() {
      if (filters.value != initialFilters) {
        filters.value = initialFilters;
      }
      return null;
    }, [initialFilters]);

    // Sync URL if state changes
    useEffect(() {
      final newParams = filters.value.toMap();
      final currentParams = context.router.current.queryParams.rawMap;

      bool changed = false;
      if (newParams.length != currentParams.length) {
        changed = true;
      } else {
        for (final key in newParams.keys) {
          if (newParams[key] != currentParams[key]) {
            changed = true;
            break;
          }
        }
      }

      if (changed) {
        Future.microtask(() {
          if (context.mounted) {
            context.router.navigate(
              FicLibraryRoute(
                searchQuery: newParams['q'],
                readStatus: newParams['status'],
                sortField: newParams['sort'],
                sortOrder: newParams['order'],
                datePreset: newParams['date_preset'],
                dateMin: newParams['date_min'],
                dateMax: newParams['date_max'],
                ratingMin: newParams['rating'],
              ),
            );
          }
        });
      }
      return null;
    }, [filters.value]);

    final db = getIt<FicsDao>();
    final errorReporter = getIt<ErrorReporter>();

    final pagingController = useMemoized(
      () => PagingController<int, Fic>(
        getNextPageKey: (state) => state.lastPageIsEmpty ? null : state.nextIntPageKey,
        fetchPage: (int pageKey) {
          try {
            return db
                .searchFics(
                  criteria: SearchCriteria(
                    query: filters.value.searchQuery,
                    readStatus: filters.value.readStatus.value,
                    ratingMin: filters.value.ratingMin,
                    addedAtFrom: filters.value.dateMin,
                    addedAtTo: filters.value.dateMax,
                  ),
                  sortField: filters.value.sortField,
                  sortDirection: filters.value.sortAscending ? 'asc' : 'desc',
                  pageKey: pageKey,
                  pageSize: 20,
                )
                .get();
          } catch (e, stackTrace) {
            if (context.mounted) {
              errorReporter.handle(
                e,
                stackTrace,
                context: context,
                message: 'Error searching fics',
              );
            }

            rethrow;
          }
        },
      ),
    );

    useEffect(() => pagingController.dispose, [pagingController]);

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

    useEffect(() {
      pagingController.refresh();
      return null;
    }, [filters.value]);

    useEffect(() {
      final sub = db.tableUpdates(.onTable(db.fics)).listen((event) {
        pagingController.refresh();
      });

      return sub.cancel;
    }, []);

    const readStatusOptions = {
      "all": "All",
      "unread": "Unread",
      "reading": "Reading",
      "finished": "Finished",
      "abandoned": "Abandoned",
    };

    final openReadStatusFilter = useCallback(() async {
      final result = await showModalBottomSheet<ReadStatus?>(
        context: context,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (modalContext) {
          return StatusFilterSheet(
            initialValue: filters.value.readStatus,
            options: readStatusOptions,
          );
        },
      );

      if (result != null) {
        filters.value = filters.value.copyWith(readStatus: result);
      }
    });

    final openSortOptions = useCallback(() async {
      final result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (context) {
          return SortFilterSheet(
            initialField: filters.value.sortField,
            initialAscending: filters.value.sortAscending,
            sortOptions: {
              SortField.addedAt.value: SortField.addedAt.label,
              SortField.finishedAt.value: SortField.finishedAt.label,
              SortField.title.value: SortField.title.label,
              SortField.author.value: SortField.author.label,
              SortField.words.value: SortField.words.label,
              SortField.rating.value: SortField.rating.label,
            },
          );
        },
      );

      if (result != null) {
        filters.value = filters.value.copyWith(
          sortField: result['sortField'] as SortField,
          sortAscending: result['sortAscending'] as bool,
        );
      }
    }, [filters.value.sortField, filters.value.sortAscending]);

    final openDateFilter = useCallback(() async {
      final result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (context) => DateFilterSheet(
          initialStartDate: filters.value.dateMin,
          initialEndDate: filters.value.dateMax,
          initialPreset: filters.value.datePreset,
        ),
      );

      filters.value = filters.value.copyWith(
        dateMin: result?['startDate'],
        dateMax: result?['endDate'],
        datePreset: (result?['preset'] ?? DateFilterPreset.all),
        clearDates: result?['startDate'] == null && result?['endDate'] == null,
      );
    }, [filters.value.dateMin, filters.value.dateMax, filters.value.datePreset]);

    final openRatingFilter = useCallback(() async {
      final result = await showModalBottomSheet<int?>(
        context: context,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (context) => RatingFilterSheet(initialRating: filters.value.ratingMin),
      );

      if (result != null) {
        filters.value = filters.value.copyWith(ratingMin: result);
      }
    }, [filters.value.ratingMin]);

    final String dateFilterLabel = useMemoized(
      () => switch (filters.value.datePreset) {
        .all => 'All Time',
        .month => 'This Month',
        .year => 'This Year',
        .lastMonth => 'Last Month',
        .lastYear => 'Last Year',
        _ when filters.value.dateMin != null && filters.value.dateMax != null =>
          '${DateFormat("MM/dd/yy").format(filters.value.dateMin!)} - ${DateFormat("MM/dd/yy").format(filters.value.dateMax!)}',
        _ => 'Date Filter',
      },
      [filters.value.dateMin, filters.value.dateMax, filters.value.datePreset],
    );

    final searchController = useTextEditingController(text: filters.value.searchQuery);
    final searchFocusNode = useFocusNode();

    final resetAllFilters = useCallback(() {
      filters.value = const LibraryFilters();
      searchController.clear();
      pagingController.refresh();
    }, [searchController, pagingController]);

    final debouncer = useMemoized(() => Debouncer(), []);
    final scrollController = useScrollController();
    final showScrollToTop = useState(false);

    useEffect(() {
      void listener() {
        if (scrollController.hasClients) {
          final isScrollingUp = scrollController.position.userScrollDirection == .forward;
          final isAboveThreshold = scrollController.offset > 200;
          showScrollToTop.value = isScrollingUp && isAboveThreshold;
        }
      }

      scrollController.addListener(listener);
      return () => scrollController.removeListener(listener);
    }, [scrollController]);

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
                        TextField(
                          controller: searchController,
                          focusNode: searchFocusNode,
                          style: context.bodyMedium,
                          decoration: InputDecoration(
                            hintText: 'Search your library...',
                            hintStyle: context.bodyMedium?.copyWith(
                              color: context.onSurfaceVariant,
                            ),
                            prefixIcon: const Icon(Icons.search, size: 20),
                            suffixIcon: filters.value.searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, size: 20),
                                    onPressed: () {
                                      searchController.clear();
                                      filters.value = filters.value.copyWith(searchQuery: '');
                                      searchFocusNode.unfocus();
                                    },
                                  )
                                : null,
                            isDense: true,
                            contentPadding: const .symmetric(horizontal: 16, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: .circular(12),
                              borderSide: .none,
                            ),
                            filled: true,
                            fillColor: context.surfaceContainerLow,
                          ),
                          onTapOutside: (_) => searchFocusNode.unfocus(),
                          onChanged: (value) {
                            debouncer.debounce(
                              duration: const Duration(milliseconds: 500),
                              onDebounce: () =>
                                  filters.value = filters.value.copyWith(searchQuery: value),
                            );
                          },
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
                                              boxShadow: filters.value.readStatus != .all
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
                                                filters.value.readStatus.label,
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                              onPressed: openReadStatusFilter,
                                            ),
                                          )
                                          .animate(target: filters.value.readStatus != .all ? 1 : 0)
                                          .tint(color: context.primary.withAlpha(50))
                                          .shake(hz: 3, rotation: 0.01),
                                      Container(
                                            decoration: BoxDecoration(
                                              borderRadius: .circular(8),
                                              boxShadow: filters.value.datePreset != .all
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
                                              ),
                                              onPressed: openDateFilter,
                                            ),
                                          )
                                          .animate(target: filters.value.datePreset != .all ? 1 : 0)
                                          .tint(color: context.primary.withAlpha(50))
                                          .shake(hz: 3, rotation: 0.01),
                                      Container(
                                            decoration: BoxDecoration(
                                              borderRadius: .circular(8),
                                              boxShadow: filters.value.ratingMin > 0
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
                                                filters.value.ratingMin > 0
                                                    ? 'Rating: ${filters.value.ratingMin / 2}+'
                                                    : 'Rating',
                                                style: const TextStyle(fontSize: 12),
                                              ),
                                              onPressed: openRatingFilter,
                                            ),
                                          )
                                          .animate(target: filters.value.ratingMin > 0 ? 1 : 0)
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
                            if (!filters.value.isDefault) ...[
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
                    noItemsFoundIndicatorBuilder: (context) {
                      if (!filters.value.isDefault) {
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
              const SliverPadding(padding: .only(bottom: 120)),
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
