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
import 'package:ficshelf/hooks/supabase_hooks.dart';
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

    final allFiltersAreDefault = useMemoized(() => filters.value.isDefault, [filters.value]);

    final pagingController = useMemoized(() => PagingController<int, Fic>(firstPageKey: 0), []);

    useEffect(() => pagingController.dispose, [pagingController]);

    final refreshTrigger = useRefreshTrigger();

    final client = useClient();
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
        final params = {
          'user_id': user.id,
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

        List<dynamic> returnedFics = await client
            .rpc("fic_search", params: params)
            .range(pageKey, pageKey + 19);

        final newFics = returnedFics.map((doc) => Fic.fromJson(doc)).toList();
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
    }, [filters.value, user, client, pagingController]);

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
        GoRouter.of(
          context,
        ).replace(result != ReadStatus.all ? '/fics?readStatus=${result.value}' : '/fics');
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
        DateFilterPreset.all => 'All Time',
        DateFilterPreset.month => 'This Month',
        DateFilterPreset.year => 'This Year',
        DateFilterPreset.lastMonth => 'Last Month',
        DateFilterPreset.lastYear => 'Last Year',
        _ when filters.value.dateMin != null && filters.value.dateMax != null =>
          '${DateFormat("MM/dd/yy").format(filters.value.dateMin!)} - ${DateFormat("MM/dd/yy").format(filters.value.dateMax!)}',
        _ => 'Date Filter',
      },
      [filters.value.dateMin, filters.value.dateMax, filters.value.datePreset],
    );

    final searchController = useTextEditingController(text: filters.value.searchQuery);

    final resetAllFilters = useCallback(() {
      filters.value = const FicListFilters();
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
              expandedHeight: kToolbarHeight * 4,
              scrolledUnderElevation: 0,
              pinned: true,
              backgroundColor: context.scaffoldBackgroundColor,
              flexibleSpace: const FlexibleSpaceBar(
                collapseMode: .parallax,
                title: Text('Fic List'),
                titlePadding: EdgeInsets.only(left: 8.0, bottom: (kToolbarHeight + 4) * 2.125),
              ),
              actions: [
                if (!allFiltersAreDefault)
                  IconButton(icon: const Icon(Icons.filter_alt_off), onPressed: resetAllFilters),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight * 2 + 4),
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .stretch,
                  spacing: 8,
                  children: [
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: 'Search',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: filters.value.searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  searchController.clear();
                                  filters.value = filters.value.copyWith(searchQuery: '');
                                  FocusScope.of(context).unfocus();
                                },
                              )
                            : null,
                        border: OutlineInputBorder(borderRadius: .circular(10), borderSide: .none),
                        filled: true,
                      ),
                      onChanged: (value) {
                        debouncer.debounce(
                          duration: const Duration(milliseconds: 500),
                          onDebounce: () =>
                              filters.value = filters.value.copyWith(searchQuery: value),
                        );
                      },
                    ).paddingOnly(right: 4),
                    Row(
                      children: [
                        Expanded(
                          child: FadingHorizontalScrollView(
                            child: Row(
                              spacing: 4,
                              children: [
                                ActionChip(
                                  avatar: const Icon(Icons.check_circle_outline, size: 16),
                                  label: Text(filters.value.readStatus.label),
                                  onPressed: openReadStatusFilter,
                                ),
                                ActionChip(
                                  avatar: const Icon(Icons.calendar_today_outlined, size: 16),
                                  label: Text(dateFilterLabel),
                                  onPressed: openDateFilter,
                                ),
                                ActionChip(
                                  avatar: const Icon(Icons.star_outline, size: 16),
                                  label: Text(
                                    filters.value.ratingMin > 0
                                        ? 'Rating: ${filters.value.ratingMin / 2}+'
                                        : 'Rating',
                                  ),
                                  onPressed: openRatingFilter,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        ActionChip(
                          avatar: const Icon(Icons.sort, size: 16),
                          label: const SizedBox.shrink(),
                          labelPadding: const EdgeInsets.symmetric(vertical: 2),
                          onPressed: openSortOptions,
                        ),
                      ],
                    ),
                  ],
                ).paddingOnly(left: 8, right: 4, bottom: 4),
              ),
            ),
            PagedSliverList<int, Fic>(
              pagingController: pagingController,
              builderDelegate: PagedChildBuilderDelegate<Fic>(
                itemBuilder: (context, item, index) => FicListItem(fic: item),
                firstPageErrorIndicatorBuilder: (context) => FicListErrorIndicator(
                  error: pagingController.error.toString(),
                  onRetry: resetAllFilters,
                ),
                noItemsFoundIndicatorBuilder: (context) {
                  if (!allFiltersAreDefault) {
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
        offset: showScrollToTop.value ? Offset.zero : const Offset(0, 1),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: showScrollToTop.value ? 1 : 0,
          child: FloatingActionButton(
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
