import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/display/fading_horizontal_scroll_view.dart';
import 'package:ficshelf/components/fic/fic_list_item_shimmer.dart';
import 'package:ficshelf/components/filter_sheets/date_filter_sheet.dart';
import 'package:ficshelf/components/filter_sheets/rating_filter_sheet.dart';
import 'package:ficshelf/components/filter_sheets/sort_filter_sheet.dart';
import 'package:ficshelf/components/filter_sheets/status_filter_sheet.dart';
import 'package:ficshelf/components/fic/fic_list_item.dart';
import 'package:ficshelf/components/fic/list_indicators.dart';
import 'package:ficshelf/hooks/error_hooks.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/models/enums.dart';
import 'package:ficshelf/models/fic.dart';
import 'package:ficshelf/models/fic_list_filters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:intl/intl.dart';

class FicListScreen extends HookWidget {
  final String? initialReadStatus;

  const FicListScreen({super.key, this.initialReadStatus});

  @override
  Widget build(BuildContext context) {
    final filters = useState(FicListFilters(readStatus: ReadStatus.fromValue(initialReadStatus)));

    final pagingController = useMemoized(() => PagingController<int, Fic>(firstPageKey: 0), []);

    useEffect(() => pagingController.dispose, [pagingController]);

    final refreshTrigger = useRefreshTrigger();

    final repository = useFicRepository();
    final user = useCurrentUser();
    final errorReporter = useErrorReporter();

    useEffect(() {
      final initialStatus = ReadStatus.fromValue(initialReadStatus);
      if (initialStatus != filters.value.readStatus) {
        filters.value = filters.value.copyWith(readStatus: initialStatus);
      }

      return null;
    }, [initialReadStatus]);

    final fetchFics = useCallback((int pageKey) async {
      if (user == null) return;

      try {
        final filtersMap = {
          if (filters.value.readStatus != .all) 'read_status': filters.value.readStatus.value,
          if (filters.value.dateMin != null)
            'start_date': filters.value.dateMin!.toUtc().toIso8601String(),
          if (filters.value.dateMax != null)
            'end_date': filters.value.dateMax!.toUtc().toIso8601String(),
          if (filters.value.ratingMin > 0) 'min_rating': filters.value.ratingMin,
          if (filters.value.searchQuery.isNotEmpty) 'search_term': filters.value.searchQuery,
          'sort_field': filters.value.sortField.value,
          'is_ascending': filters.value.sortAscending,
        };

        final newFics = await repository.getFics(
          userId: user.id,
          filters: filtersMap,
          pageKey: pageKey,
          pageSize: 20,
        );
        final isLastPage = newFics.length < 20;

        final previousItems = pageKey == 0 ? <Fic>[] : (pagingController.itemList ?? []);

        pagingController.value = PagingState<int, Fic>(
          itemList: [...previousItems, ...newFics],
          nextPageKey: isLastPage ? null : pageKey + newFics.length,
          error: null,
        );
      } catch (e, stackTrace) {
        errorReporter.log(e, stackTrace);
        pagingController.error = e;
      }
    }, [filters.value, user, repository, pagingController]);

    useEffect(() {
      pagingController.addPageRequestListener(fetchFics);
      return () => pagingController.removePageRequestListener(fetchFics);
    }, [pagingController, fetchFics]);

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

      if (result != null && context.mounted) {
        context.replace(result != ReadStatus.all ? '/fics?readStatus=${result.value}' : '/fics');
      }
    }, [filters.value.readStatus]);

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

      if (result != null) {
        filters.value = filters.value.copyWith(
          dateMin: result['startDate'],
          dateMax: result['endDate'],
          datePreset: result['preset'] as DateFilterPreset,
        );
      }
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

    final resetAllFilters = useCallback(() {
      filters.value = const FicListFilters();
      context.replace('/fics');
      searchController.clear();
      pagingController.refresh();
    }, [searchController, pagingController]);

    useEffect(() {
      pagingController.refresh();
      return null;
    }, [filters.value, refreshTrigger.value]);

    final debouncer = useMemoized(() => Debouncer(), []);
    final scrollController = useScrollController();
    final showScrollToTop = useState(false);

    useEffect(() {
      void listener() {
        if (scrollController.hasClients) {
          final isScrollingUp =
              scrollController.position.userScrollDirection == ScrollDirection.forward;
          final isAboveThreshold = scrollController.offset > 200;
          showScrollToTop.value = isScrollingUp && isAboveThreshold;
        }
      }

      scrollController.addListener(listener);
      return () => scrollController.removeListener(listener);
    }, [scrollController]);

    return Scaffold(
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
              backgroundColor: context.scaffoldBackgroundColor,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              title: const Text("Fic List"),
              expandedHeight: kToolbarHeight * 2.8 - 4,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight * 2 - 4),
                child: Container(
                  color: context.scaffoldBackgroundColor,
                  padding: const EdgeInsets.only(left: 8, right: 8, bottom: 8),
                  child: Column(
                    mainAxisSize: .min,
                    crossAxisAlignment: .stretch,
                    spacing: 8,
                    children: [
                      TextField(
                        controller: searchController,
                        style: context.bodyMedium,
                        decoration: InputDecoration(
                          hintText: 'Search your library...',
                          hintStyle: context.bodyMedium?.copyWith(color: context.onSurfaceVariant),
                          prefixIcon: const Icon(Icons.search, size: 20),
                          suffixIcon: filters.value.searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.clear, size: 20),
                                  onPressed: () {
                                    searchController.clear();
                                    filters.value = filters.value.copyWith(searchQuery: '');
                                    FocusScope.of(context).unfocus();
                                  },
                                )
                              : null,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          filled: true,
                          fillColor: context.surfaceContainerHighest.withAlpha(100),
                        ),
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
                                children: [
                                  ActionChip(
                                    padding: const .symmetric(horizontal: 8, vertical: 4),
                                    materialTapTargetSize: .shrinkWrap,
                                    avatar: const Icon(Icons.check_circle_outline, size: 14),
                                    label: Text(
                                      filters.value.readStatus.label,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onPressed: openReadStatusFilter,
                                  ),
                                  ActionChip(
                                    padding: const .symmetric(horizontal: 8, vertical: 4),
                                    materialTapTargetSize: .shrinkWrap,
                                    avatar: const Icon(Icons.calendar_today_outlined, size: 14),
                                    label: Text(
                                      dateFilterLabel,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    onPressed: openDateFilter,
                                  ),
                                  ActionChip(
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
                                ],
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
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            PagedSliverList<int, Fic>(
              pagingController: pagingController,
              builderDelegate: PagedChildBuilderDelegate<Fic>(
                itemBuilder: (context, item, index) => FicListItem(fic: item, first: index == 0),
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
                firstPageProgressIndicatorBuilder: (context) =>
                    Column(children: [for (var i = 0; i < 5; i++) const FicListItemShimmer()]),
                newPageProgressIndicatorBuilder: (context) => const FicListItemShimmer(),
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
          child: FloatingActionButton(
            heroTag: 'fic_list_scroll_to_top',
            mini: true,
            backgroundColor: context.inversePrimary,
            onPressed: () {
              scrollController.animateTo(
                0,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeInOut,
              );
            },
            child: const Icon(Icons.keyboard_arrow_up),
          ).paddingOnly(bottom: 56),
        ),
      ),
    );
  }
}
