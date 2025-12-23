import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fic/fic_list_item.dart';
import 'package:ficshelf/components/forms/star_rating_input.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/supabase_hooks.dart';
import 'package:ficshelf/models/fic.dart';
import 'package:ficshelf/screens/dashboard/date_filter_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class FicListScreen extends HookWidget {
  final String? readStatus;

  const FicListScreen({super.key, this.readStatus});

  @override
  Widget build(BuildContext context) {
    final searchQuery = useState('');
    final debouncedSearchQuery = useState('');
    useEffect(() {
      final timer = Timer(const Duration(milliseconds: 500), () {
        debouncedSearchQuery.value = searchQuery.value;
      });
      return timer.cancel;
    }, [searchQuery.value]);
    final readStatusFilter = useState(readStatus ?? 'all');
    final sortField = useState('added_at');
    final sortAscending = useState(false);
    final startDate = useState<DateTime?>(null);
    final endDate = useState<DateTime?>(null);
    final minRating = useState(0);
    final preset = useState<String?>('all');
    final error = useState<String?>(null);

    final allFiltersAreDefault = useMemoized(
      () =>
          searchQuery.value.isEmpty &&
          readStatusFilter.value == 'all' &&
          startDate.value == null &&
          endDate.value == null &&
          minRating.value == 0 &&
          sortField.value == 'added_at' &&
          !sortAscending.value,
      [
        searchQuery.value,
        readStatusFilter.value,
        startDate.value,
        endDate.value,
        minRating.value,
        sortField.value,
        sortAscending.value,
      ],
    );

    final loadedFics = useState(<Fic>[]);
    final lastDocument = useState(-1);
    final hasMore = useState(true);
    final isLoadingMore = useState(false);

    final refreshTrigger = useRefreshTrigger();

    final client = useClient();
    final user = useCurrentUser();

    useEffect(() {
      if ((readStatus ?? "all") != readStatusFilter.value) {
        readStatusFilter.value = readStatus ?? "all";
      }

      return null;
    }, [readStatus]);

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

          if (readStatusFilter.value != 'all') {
            params['read_status'] = readStatusFilter.value;
          }

          if (startDate.value != null) {
            params['start_date'] = startDate.value!.toUtc().toIso8601String();
          }

          if (endDate.value != null) {
            params['end_date'] = endDate.value!.toUtc().toIso8601String();
          }

          if (minRating.value > 0) {
            params['min_rating'] = minRating.value;
          }

          final searchQueryValue = debouncedSearchQuery.value;
          if (searchQueryValue.isNotEmpty) {
            params['search_term'] = searchQueryValue;
          }

          var first = (startAfterDoc ?? -1) + 1;

          params['sort_field'] = sortField.value;
          params['is_ascending'] = sortAscending.value;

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
      [
        sortField.value,
        sortAscending.value,
        debouncedSearchQuery.value,
        readStatusFilter.value,
        startDate.value,
        endDate.value,
        minRating.value,
      ],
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

    final openReadStatusFilter = useCallback(() {
      showModalBottomSheet<void>(
        context: context,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (modalContext) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: context.colorScheme.outline.withAlpha(128),
                ),
              ).toCenter().paddingSymmetric(vertical: 12),
              RadioGroup<String>(
                groupValue: readStatusFilter.value,
                onChanged: (value) {
                  if (value != null) {
                    readStatusFilter.value = value;
                    Navigator.pop(modalContext);
                  }
                },
                child: Column(
                  mainAxisSize: .min,
                  children: [
                    for (final entry in readStatusOptions.entries)
                      RadioListTile<String>(title: Text(entry.value), value: entry.key),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          );
        },
      );
    }, [readStatusFilter]);

    final openSortOptions = useCallback(() {
      showModalBottomSheet(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        useRootNavigator: true,
        builder: (context) {
          return HookBuilder(
            builder: (context) {
              final localField = useState(sortField.value);
              final localAscending = useState(sortAscending.value);

              final apply = () {
                sortField.value = localField.value;
                sortAscending.value = localAscending.value;
                Navigator.pop(context);
              };

              const sortOptions = {
                "added_at": "Date Added",
                "finished_at": "Date Finished",
                "title": "Title",
                "author": "Author",
                "words": "Word Count",
                "rating": "Rating",
              };

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    width: 48,
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      color: context.colorScheme.outline.withAlpha(128),
                    ),
                  ).toCenter().paddingSymmetric(vertical: 12),
                  Text(
                    "Sort By",
                    style: context.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ).paddingSymmetric(horizontal: 16),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 4,
                    runSpacing: -4,
                    alignment: .center,
                    children: sortOptions.entries.map((e) {
                      return ChoiceChip(
                        label: Text(e.value),
                        selected: localField.value == e.key,
                        onSelected: (selected) {
                          if (selected) localField.value = e.key;
                        },
                      );
                    }).toList(),
                  ).paddingSymmetric(horizontal: 16),
                  const SizedBox(height: 12),
                  Text(
                    "Order",
                    style: context.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ).paddingSymmetric(horizontal: 16),
                  const SizedBox(height: 12),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: true,
                        label: Text("Ascending"),
                        icon: Icon(Icons.arrow_upward),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text("Descending"),
                        icon: Icon(Icons.arrow_downward),
                      ),
                    ],
                    selected: {localAscending.value},
                    onSelectionChanged: (newSelection) {
                      localAscending.value = newSelection.first;
                    },
                  ).paddingSymmetric(horizontal: 16),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: apply,
                    child: const Text("Apply Sort"),
                  ).paddingSymmetric(horizontal: 16, vertical: 8),
                  const SizedBox(height: 16),
                ],
              );
            },
          );
        },
      );
    }, [sortField, sortAscending]);

    final openDateFilter = useCallback(() async {
      final result = await showModalBottomSheet<Map<String, dynamic>>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (context) => DateFilterSheet(
          initialStartDate: startDate.value,
          initialEndDate: endDate.value,
          initialPreset: preset.value,
        ),
      );

      if (result != null) {
        startDate.value = result['startDate'];
        endDate.value = result['endDate'];
        preset.value = result['preset'];
      }
    }, [startDate.value, endDate.value, preset.value]);

    final openRatingFilter = useCallback(() {
      showModalBottomSheet(
        context: context,
        useSafeArea: true,
        useRootNavigator: true,
        builder: (context) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: context.colorScheme.outline.withAlpha(128),
                ),
              ).toCenter().paddingSymmetric(vertical: 12),
              Text(
                "Minimum Rating",
                style: context.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ).paddingOnly(bottom: 16),
              StarRatingInput(
                value: minRating.value,
                size: 40,
                onChanged: (v) {
                  minRating.value = v;
                  Navigator.pop(context);
                },
              ),
              const SizedBox(height: 16),
              if (minRating.value > 0)
                TextButton(
                  onPressed: () {
                    minRating.value = 0;
                    Navigator.pop(context);
                  },
                  child: const Text("Clear Filter"),
                ),
              const SizedBox(height: 32),
            ],
          );
        },
      );
    }, [minRating]);

    final String dateFilterLabel = useMemoized(() {
      if (preset.value == 'all' || preset.value == null) return 'All Time';
      if (preset.value == 'month') return 'This Month';
      if (preset.value == 'year') return 'This Year';
      if (preset.value == 'lastMonth') return 'Last Month';
      if (preset.value == 'lastYear') return 'Last Year';
      if (preset.value == 'custom' && startDate.value != null && endDate.value != null) {
        return '${DateFormat("MM/dd/yy").format(startDate.value!)} - ${DateFormat("MM/dd/yy").format(endDate.value!)}';
      }
      if (startDate.value != null && endDate.value != null) {
        return '${DateFormat("MM/dd/yy").format(startDate.value!)} - ${DateFormat("MM/dd/yy").format(endDate.value!)}';
      }
      return 'Date Filter';
    }, [startDate.value, endDate.value, preset.value]);

    final searchController = useTextEditingController(text: searchQuery.value);
    final scrollController = useScrollController();

    final resetAllFilters = useCallback(() {
      searchQuery.value = '';
      debouncedSearchQuery.value = '';
      readStatusFilter.value = 'all';
      sortField.value = 'added_at';
      sortAscending.value = false;
      startDate.value = null;
      endDate.value = null;
      minRating.value = 0;
      preset.value = 'all';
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
        sortField.value,
        sortAscending.value,
        debouncedSearchQuery.value,
        readStatusFilter.value,
        startDate.value,
        endDate.value,
        minRating.value,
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

    useEffect(() {
      searchController.addListener(() {
        if (searchQuery.value != searchController.text) {
          searchQuery.value = searchController.text;
        }
      });
      return null;
    }, [searchController]);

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
                        suffixIcon: searchQuery.value.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  searchController.clear();
                                  searchQuery.value = '';
                                  FocusScope.of(context).unfocus();
                                },
                              )
                            : null,
                        border: OutlineInputBorder(borderRadius: .circular(10), borderSide: .none),
                        filled: true,
                      ),
                      onChanged: (value) => searchQuery.value = value,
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
                                showRightFade.value =
                                    position.pixels < position.maxScrollExtent;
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
                                      showLeftFade.value
                                          ? Colors.transparent
                                          : Colors.white,
                                      Colors.white,
                                      Colors.white,
                                      showRightFade.value
                                          ? Colors.transparent
                                          : Colors.white,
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
                                        avatar: const Icon(
                                          Icons.check_circle_outline,
                                          size: 16,
                                        ),
                                        label: Text(
                                          readStatusOptions[readStatusFilter.value] ??
                                              'Status',
                                        ),
                                        onPressed: openReadStatusFilter,
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.calendar_today_outlined,
                                          size: 16,
                                        ),
                                        label: Text(dateFilterLabel),
                                        onPressed: openDateFilter,
                                      ),
                                      ActionChip(
                                        avatar: const Icon(
                                          Icons.star_outline,
                                          size: 16,
                                        ),
                                        label: Text(
                                          minRating.value > 0
                                              ? 'Rating: ${minRating.value / 2}+'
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
