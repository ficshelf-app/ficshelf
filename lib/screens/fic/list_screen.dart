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

enum FicSortOption {
  recentlyAdded,
  leastRecentlyAdded,
  recentlyFinished,
  titleAz,
  titleZa,
  authorAz,
  authorZa,
  mostWords,
  fewestWords,
  highestRating,
}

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
    final sortOption = useState(FicSortOption.recentlyAdded);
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
          minRating.value == 0,
      [searchQuery.value, readStatusFilter.value, startDate.value, endDate.value, minRating.value],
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

          final (String column, bool ascending) sortProps = switch (sortOption.value) {
            FicSortOption.titleAz => ('title', true),
            FicSortOption.titleZa => ('title', false),
            FicSortOption.authorAz => ('author', true),
            FicSortOption.authorZa => ('author', false),
            FicSortOption.mostWords => ('words', false),
            FicSortOption.fewestWords => ('words', true),
            FicSortOption.leastRecentlyAdded => ('added_at', true),
            FicSortOption.recentlyAdded => ('added_at', false),
            FicSortOption.recentlyFinished => ('finished_at', false),
            FicSortOption.highestRating => ('rating', false),
          };

          params['sort_field'] = sortProps.$1;
          params['is_ascending'] = sortProps.$2;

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
        sortOption.value,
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
          return Column(
            mainAxisSize: .min,
            children: [
              Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  color: context.colorScheme.outline.withAlpha(128),
                ),
              ).toCenter().paddingOnly(bottom: 16),
              RadioGroup<FicSortOption>(
                groupValue: sortOption.value,
                onChanged: (value) {
                  if (value != null) {
                    sortOption.value = value;
                    Navigator.pop(context);
                  }
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final option in FicSortOption.values)
                      RadioListTile<FicSortOption>(
                        title: switch (option) {
                          FicSortOption.recentlyAdded => const Text('Recently Added'),
                          FicSortOption.leastRecentlyAdded => const Text('Least Recently Added'),
                          FicSortOption.recentlyFinished => const Text('Recently Finished'),
                          FicSortOption.titleAz => RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(text: 'Title A', style: context.bodyLarge),
                                WidgetSpan(
                                  child: Icon(
                                    Icons.east_rounded,
                                    size: context.bodyMedium!.fontSize,
                                  ).paddingOnly(bottom: 2, left: 2, right: 2),
                                ),
                                TextSpan(text: 'Z', style: context.bodyLarge),
                              ],
                            ),
                          ),
                          FicSortOption.titleZa => RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(text: 'Title Z', style: context.bodyLarge),
                                WidgetSpan(
                                  child: Icon(
                                    Icons.east_rounded,
                                    size: context.bodyMedium!.fontSize,
                                  ).paddingOnly(bottom: 2, left: 2, right: 2),
                                ),
                                TextSpan(text: 'A', style: context.bodyLarge),
                              ],
                            ),
                          ),
                          FicSortOption.authorAz => RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(text: 'Author A', style: context.bodyLarge),
                                WidgetSpan(
                                  child: Icon(
                                    Icons.east_rounded,
                                    size: context.bodyMedium!.fontSize,
                                  ).paddingOnly(bottom: 2, left: 2, right: 2),
                                ),
                                TextSpan(text: 'Z', style: context.bodyLarge),
                              ],
                            ),
                          ),
                          FicSortOption.authorZa => RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(text: 'Author Z', style: context.bodyLarge),
                                WidgetSpan(
                                  child: Icon(
                                    Icons.east_rounded,
                                    size: context.bodyMedium!.fontSize,
                                  ).paddingOnly(bottom: 2, left: 2, right: 2),
                                ),
                                TextSpan(text: 'A', style: context.bodyLarge),
                              ],
                            ),
                          ),
                          FicSortOption.mostWords => const Text('Most Words'),
                          FicSortOption.fewestWords => const Text('Fewest Words'),
                          FicSortOption.highestRating => const Text('Highest Rating'),
                        },
                        value: option,
                      ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ],
          ).paddingOnly(top: 16);
        },
      );
    }, [sortOption]);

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
      sortOption.value = FicSortOption.recentlyAdded;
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
        sortOption.value,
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
                        hintText: 'Search by title or author...',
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
                    ),
                    Row(
                      children: [
                        ActionChip(
                          avatar: const Icon(Icons.check_circle_outline, size: 16),
                          label: Text(readStatusOptions[readStatusFilter.value] ?? 'Status'),
                          onPressed: openReadStatusFilter,
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          avatar: const Icon(Icons.calendar_today_outlined, size: 16),
                          label: Text(dateFilterLabel),
                          onPressed: openDateFilter,
                        ),
                        const SizedBox(width: 8),
                        ActionChip(
                          avatar: const Icon(Icons.star_outline, size: 16),
                          label: Text(minRating.value > 0 ? '${minRating.value / 2}+' : 'Rating'),
                          onPressed: openRatingFilter,
                        ),
                        const Spacer(),
                        ActionChip(
                          avatar: const Icon(Icons.sort, size: 16),
                          label: const Text('Sort'),
                          onPressed: openSortOptions,
                        ),
                      ],
                    ),
                  ],
                ).paddingOnly(left: 8, right: 8, bottom: 4),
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
