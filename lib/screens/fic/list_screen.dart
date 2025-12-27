import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/filter_sheets/date_filter_sheet.dart';
import 'package:ficshelf/components/filter_sheets/rating_filter_sheet.dart';
import 'package:ficshelf/components/filter_sheets/sort_filter_sheet.dart';
import 'package:ficshelf/components/filter_sheets/status_filter_sheet.dart';
import 'package:ficshelf/components/fic/fic_list_item.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/supabase_hooks.dart';
import 'package:ficshelf/models/fic.dart';
import 'package:ficshelf/models/fic_list_filters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FicListScreen extends HookWidget {
  final String? initialReadStatus;

  const FicListScreen({super.key, this.initialReadStatus});

  @override
  Widget build(BuildContext context) {
    final filters = useState(FicListFilters(readStatus: initialReadStatus ?? 'all'));
    final error = useState<String?>(null);

    final allFiltersAreDefault = useMemoized(
      () => filters.value.isDefault,
      [filters.value],
    );

    final loadedFics = useState(<Fic>[]);
    final lastDocument = useState(-1);
    final hasMore = useState(true);
    final isLoadingMore = useState(false);

    final refreshTrigger = useRefreshTrigger();

    final client = useClient();
    final user = useCurrentUser();

    useEffect(() {
      if ((initialReadStatus ?? "all") != filters.value.readStatus) {
        filters.value = filters.value.copyWith(readStatus: initialReadStatus ?? "all");
      }

      return null;
    }, [initialReadStatus]);

    final fetchFics = useCallback(
      (int? startAfterDoc, {bool reset = false}) async {
        if (reset) {
          error.value = null;
          loadedFics.value = [];
          lastDocument.value = -1;
          hasMore.value = true;
        } else if (!hasMore.value) {
          return;
        }

        isLoadingMore.value = true;

        try {
          Map<String, dynamic> params = {'user_id': user!.id};

          if (filters.value.readStatus != 'all') {
            params['read_status'] = filters.value.readStatus;
          }

          if (filters.value.dateMin != null) {
            params['start_date'] = filters.value.dateMin!.toUtc().toIso8601String();
          }

          if (filters.value.dateMax != null) {
            params['end_date'] = filters.value.dateMax!.toUtc().toIso8601String();
          }

          if (filters.value.ratingMin > 0) {
            params['min_rating'] = filters.value.ratingMin;
          }

          if (filters.value.searchQuery.isNotEmpty) {
            params['search_term'] = filters.value.searchQuery;
          }

          var first = (startAfterDoc ?? -1) + 1;

          params['sort_field'] = filters.value.sortField;
          params['is_ascending'] = filters.value.sortAscending;

          List<dynamic> returnedFics = await client
              .rpc("fic_search", params: params)
              .range(first, first + 19);

          if (returnedFics.isEmpty) {
            hasMore.value = false;
          } else {
            final newFics = returnedFics.map((doc) => Fic.fromJson(doc)).toList();
            loadedFics.value = [...loadedFics.value, ...newFics];
            lastDocument.value = first + returnedFics.length;
            hasMore.value = returnedFics.length == 20;
          }
        } catch (e) {
          debugPrintStack(label: e.toString());
          error.value = 'Failed to load fics: ${e.toString()}';
          hasMore.value = false;
          loadedFics.value = [];
        } finally {
          isLoadingMore.value = false;
        }
      },
      [filters.value],
    );

    final resetAndFetchFics = useCallback(() async {
      await fetchFics(null, reset: true);
    }, [fetchFics]);

    const readStatusOptions = {
      "all": "All",
      "unread": "Unread",
      "reading": "Reading",
      "finished": "Finished",
      "abandoned": "Abandoned",
    };

    final openReadStatusFilter = useCallback(() async {
      final result = await showModalBottomSheet<String?>(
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
        ).replace(result != 'all' ? '/fics?readStatus=$result' : '/fics');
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
              "added_at": "Date Added",
              "finished_at": "Date Finished",
              "title": "Title",
              "author": "Author",
              "words": "Word Count",
              "rating": "Rating",
            },
          );
        },
      );

      if (result != null) {
        filters.value = filters.value.copyWith(
          sortField: result['sortField'],
          sortAscending: result['sortAscending'],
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
          datePreset: result['preset'],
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

    final String dateFilterLabel = useMemoized(() {
      if (filters.value.datePreset == 'all' || filters.value.datePreset == null) return 'All Time';
      if (filters.value.datePreset == 'month') return 'This Month';
      if (filters.value.datePreset == 'year') return 'This Year';
      if (filters.value.datePreset == 'lastMonth') return 'Last Month';
      if (filters.value.datePreset == 'lastYear') return 'Last Year';
      if (filters.value.datePreset == 'custom' &&
          filters.value.dateMin != null &&
          filters.value.dateMax != null) {
        return '${DateFormat("MM/dd/yy").format(filters.value.dateMin!)} - ${DateFormat("MM/dd/yy").format(filters.value.dateMax!)}';
      }
      if (filters.value.dateMin != null && filters.value.dateMax != null) {
        return '${DateFormat("MM/dd/yy").format(filters.value.dateMin!)} - ${DateFormat("MM/dd/yy").format(filters.value.dateMax!)}';
      }
      return 'Date Filter';
    }, [filters.value.dateMin, filters.value.dateMax, filters.value.datePreset]);

    final searchController = useTextEditingController(text: filters.value.searchQuery);
    final scrollController = useScrollController();

    final resetAllFilters = useCallback(() {
      filters.value = const FicListFilters();
      error.value = null;
      searchController.clear();
      resetAndFetchFics();
    }, [searchController, resetAndFetchFics]);

    useEffect(
      () {
        resetAndFetchFics();
        return null;
      },
      [
        filters.value,
        refreshTrigger.value,
        error.value,
      ],
    );

    final debouncer = Debouncer();

    useEffect(() {
      void onScroll() {
        if (scrollController.position.pixels > scrollController.position.maxScrollExtent * 0.8 &&
            !isLoadingMore.value &&
            hasMore.value) {
          debouncer.debounce(
            duration: const Duration(milliseconds: 500),
            type: BehaviorType.leadingEdge,
            onDebounce: () => fetchFics(lastDocument.value),
          );
        }
      }

      scrollController.addListener(onScroll);
      return () => scrollController.removeListener(onScroll);
    }, [scrollController, fetchFics]);

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          refreshTrigger.value++;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: scrollController,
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
                          onDebounce: () => filters.value = filters.value.copyWith(searchQuery: value),
                        );
                      },
                    ).paddingOnly(right: 4),
                    Row(
                      children: [
                        Expanded(
                          child: HookBuilder(
                            builder: (context) {
                              final scrollController = useScrollController();
                              final showLeftFade = useState(false);
                              final showRightFade = useState(true);

                              void onScroll() {
                                if (!scrollController.hasClients) return;
                                final position = scrollController.position;
                                showLeftFade.value = position.pixels > 0;
                                showRightFade.value = position.pixels < position.maxScrollExtent;
                              }

                              useEffect(() {
                                // Initial check after build
                                WidgetsBinding.instance.addPostFrameCallback((_) => onScroll());
                                scrollController.addListener(onScroll);
                                return () => scrollController.removeListener(onScroll);
                              }, [scrollController]);

                              return ShaderMask(
                                shaderCallback: (Rect bounds) {
                                  return LinearGradient(
                                    begin: Alignment.centerLeft,
                                    end: Alignment.centerRight,
                                    colors: [
                                      showLeftFade.value ? Colors.transparent : Colors.white,
                                      Colors.white,
                                      Colors.white,
                                      showRightFade.value ? Colors.transparent : Colors.white,
                                    ],
                                    stops: const [0.0, 0.1, 0.9, 1.0],
                                  ).createShader(bounds);
                                },
                                blendMode: BlendMode.dstIn,
                                child: SingleChildScrollView(
                                  controller: scrollController,
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    spacing: 4,
                                    children: [
                                      ActionChip(
                                        avatar: const Icon(Icons.check_circle_outline, size: 16),
                                        label: Text(
                                          readStatusOptions[filters.value.readStatus] ?? 'Status',
                                        ),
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
                              );
                            },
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
            if (isLoadingMore.value && loadedFics.value.isEmpty)
              SliverFillRemaining(child: const CircularProgressIndicator().toCenter())
            else if (error.value != null)
              SliverFillRemaining(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline, size: 120, color: context.colorScheme.error),
                    const SizedBox(height: 24),
                    Text("Error!", style: context.headlineSmall, textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Text(
                      error.value!,
                      style: context.bodyLarge,
                      textAlign: TextAlign.center,
                    ).paddingSymmetric(horizontal: 24),
                    const SizedBox(height: 24),
                    TextButton.icon(
                      onPressed: resetAllFilters,
                      icon: const Icon(Icons.refresh),
                      label: const Text("Reset Filters"),
                    ),
                  ],
                ).toCenter(),
              )
            else if (loadedFics.value.isEmpty && !isLoadingMore.value && !allFiltersAreDefault)
              SliverFillRemaining(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.filter_alt_off, size: 120, color: context.primary.withAlpha(128)),
                    const SizedBox(height: 24),
                    Text(
                      "No matching fics!",
                      style: context.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Try adjusting your filters or clearing them to see more stories.',
                      style: context.bodyLarge,
                      textAlign: TextAlign.center,
                    ).paddingSymmetric(horizontal: 24),
                    const SizedBox(height: 24),
                    TextButton.icon(
                      onPressed: resetAllFilters,
                      icon: const Icon(Icons.clear),
                      label: const Text("Clear Filters"),
                    ),
                  ],
                ).toCenter(),
              )
            else if (loadedFics.value.isEmpty && !isLoadingMore.value)
              SliverFillRemaining(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.bookmark_add_outlined,
                      size: 120,
                      color: context.primary.withAlpha(128),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "Your library awaits!",
                      style: context.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No fics in your list yet. Start by adding your favorite stories!',
                      style: context.bodyLarge,
                      textAlign: TextAlign.center,
                    ).paddingSymmetric(horizontal: 24),
                  ],
                ).toCenter(),
              )
            else
              SliverList.builder(
                itemCount: loadedFics.value.length + (hasMore.value ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == loadedFics.value.length) {
                    if (hasMore.value) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32.0, horizontal: 8.0),
                        child: const CircularProgressIndicator().toCenter(),
                      );
                    } else {
                      return nil;
                    }
                  }
                  final ficDoc = loadedFics.value[index];
                  return FicListItem(fic: ficDoc);
                },
              ),
          ],
        ),
      ),
    );
  }
}
