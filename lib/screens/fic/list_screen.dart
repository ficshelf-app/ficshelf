import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/fic/fic_list_item.dart';
import 'package:fic_tracker/components/forms/single_select_button.dart';
import 'package:fic_tracker/hooks/refresh_trigger_hook.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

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
}

class FicListScreen extends HookWidget {
  const FicListScreen({super.key});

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
    final readStatusFilter = useState('all');
    final sortOption = useState(FicSortOption.recentlyAdded);
    final error = useState<String?>(null);

    final allFiltersAreDefault = useMemoized(
      () => searchQuery.value.isEmpty && readStatusFilter.value == 'all',
      [searchQuery.value, readStatusFilter.value],
    );

    final loadedFics = useState<List<Fic>>([]);
    final lastDocument = useState(-1);
    final hasMore = useState(true);
    final isLoadingMore = useState(false);

    final refreshTrigger = useRefreshTrigger();

    final client = useClient();
    final user = useCurrentUser();

    final fetchFics = useCallback((
      int? startAfterDoc, {
      bool reset = false,
    }) async {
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

        final searchQueryValue = debouncedSearchQuery.value;
        if (searchQueryValue.isNotEmpty) {
          params['search_term'] = searchQueryValue;
        }

        var first = (startAfterDoc ?? -1) + 1;

        final (String column, bool ascending) sortProps =
            switch (sortOption.value) {
              FicSortOption.titleAz => ('title', true),
              FicSortOption.titleZa => ('title', false),
              FicSortOption.authorAz => ('author', true),
              FicSortOption.authorZa => ('author', false),
              FicSortOption.mostWords => ('words', false),
              FicSortOption.fewestWords => ('words', true),
              FicSortOption.leastRecentlyAdded => ('added_at', true),
              FicSortOption.recentlyAdded => ('added_at', false),
              FicSortOption.recentlyFinished => ('finished_at', false),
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
    }, [sortOption.value, debouncedSearchQuery.value, readStatusFilter.value]);

    final resetAndFetchFics = useCallback(() async {
      await fetchFics(null, reset: true);
    }, [fetchFics]);

    final searchController = useTextEditingController(text: searchQuery.value);
    final scrollController = useScrollController();

    final resetAllFilters = useCallback(() {
      searchQuery.value = '';
      debouncedSearchQuery.value = '';
      readStatusFilter.value = 'all';
      sortOption.value = FicSortOption.recentlyAdded;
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
        refreshTrigger.value,
        error.value,
      ],
    );

    final debouncer = Debouncer();

    useEffect(() {
      void onScroll() {
        if (scrollController.position.pixels >
                scrollController.position.maxScrollExtent * 0.8 &&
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
                titlePadding: EdgeInsets.only(
                  left: 8.0,
                  bottom: (kToolbarHeight + 4) * 2.125,
                ),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.sort),
                  onPressed: () {
                    showModalBottomSheet(
                      context: context,
                      useSafeArea: true,
                      isScrollControlled: true,
                      builder: (context) {
                        return Column(
                          mainAxisSize: .min,
                          children: [
                            Container(
                              width: 48,
                              height: 4,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                color: context.colorScheme.outline.withAlpha(
                                  128,
                                ),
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
                                        FicSortOption.recentlyAdded =>
                                          const Text('Recently Added'),
                                        FicSortOption.leastRecentlyAdded =>
                                          const Text('Least Recently Added'),
                                        FicSortOption.recentlyFinished =>
                                          const Text('Recently Finished'),
                                        FicSortOption.titleAz => RichText(
                                          text: TextSpan(
                                            children: [
                                              TextSpan(
                                                text: 'Title A',
                                                style: context.bodyLarge,
                                              ),
                                              WidgetSpan(
                                                child:
                                                    Icon(
                                                      Icons.east_rounded,
                                                      size: context
                                                          .bodyMedium!
                                                          .fontSize,
                                                    ).paddingOnly(
                                                      bottom: 2,
                                                      left: 2,
                                                      right: 2,
                                                    ),
                                              ),
                                              TextSpan(
                                                text: 'Z',
                                                style: context.bodyLarge,
                                              ),
                                            ],
                                          ),
                                        ),
                                        FicSortOption.titleZa => RichText(
                                          text: TextSpan(
                                            children: [
                                              TextSpan(
                                                text: 'Title Z',
                                                style: context.bodyLarge,
                                              ),
                                              WidgetSpan(
                                                child:
                                                    Icon(
                                                      Icons.east_rounded,
                                                      size: context
                                                          .bodyMedium!
                                                          .fontSize,
                                                    ).paddingOnly(
                                                      bottom: 2,
                                                      left: 2,
                                                      right: 2,
                                                    ),
                                              ),
                                              TextSpan(
                                                text: 'A',
                                                style: context.bodyLarge,
                                              ),
                                            ],
                                          ),
                                        ),
                                        FicSortOption.authorAz => RichText(
                                          text: TextSpan(
                                            children: [
                                              TextSpan(
                                                text: 'Author A',
                                                style: context.bodyLarge,
                                              ),
                                              WidgetSpan(
                                                child:
                                                    Icon(
                                                      Icons.east_rounded,
                                                      size: context
                                                          .bodyMedium!
                                                          .fontSize,
                                                    ).paddingOnly(
                                                      bottom: 2,
                                                      left: 2,
                                                      right: 2,
                                                    ),
                                              ),
                                              TextSpan(
                                                text: 'Z',
                                                style: context.bodyLarge,
                                              ),
                                            ],
                                          ),
                                        ),
                                        FicSortOption.authorZa => RichText(
                                          text: TextSpan(
                                            children: [
                                              TextSpan(
                                                text: 'Author Z',
                                                style: context.bodyLarge,
                                              ),
                                              WidgetSpan(
                                                child:
                                                    Icon(
                                                      Icons.east_rounded,
                                                      size: context
                                                          .bodyMedium!
                                                          .fontSize,
                                                    ).paddingOnly(
                                                      bottom: 2,
                                                      left: 2,
                                                      right: 2,
                                                    ),
                                              ),
                                              TextSpan(
                                                text: 'A',
                                                style: context.bodyLarge,
                                              ),
                                            ],
                                          ),
                                        ),
                                        FicSortOption.mostWords => const Text(
                                          'Most Words',
                                        ),
                                        FicSortOption.fewestWords => const Text(
                                          'Fewest Words',
                                        ),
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
                  },
                ),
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
                        border: OutlineInputBorder(
                          borderRadius: .circular(10),
                          borderSide: .none,
                        ),
                        filled: true,
                      ),
                      onChanged: (value) => searchQuery.value = value,
                    ),
                    SingleSelectButton(
                      selected: readStatusFilter.value,
                      showSelectedIcon: false,
                      options: {
                        "all": "All",
                        "unread": "Unread",
                        "reading": "Reading",
                        "finished": "Finished",
                      },
                      style: SegmentedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: .circular(8),
                        ),
                        selectedBackgroundColor: context.primaryContainer,
                        visualDensity: .standard,
                      ),
                      onChanged: (value) => readStatusFilter.value = value!,
                    ),
                  ],
                ).paddingOnly(left: 8, right: 8, bottom: 4),
              ),
            ),
            if (isLoadingMore.value && loadedFics.value.isEmpty)
              SliverFillRemaining(
                child: const CircularProgressIndicator().toCenter(),
              )
            else if (error.value != null)
              SliverFillRemaining(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 120,
                      color: context.colorScheme.error,
                    ),
                    const SizedBox(height: 24),
                    Text(
                      "Error!",
                      style: context.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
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
            else if (loadedFics.value.isEmpty &&
                !isLoadingMore.value &&
                !allFiltersAreDefault)
              SliverFillRemaining(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.filter_alt_off,
                      size: 120,
                      color: context.primary.withAlpha(128),
                    ),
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
                        padding: const EdgeInsets.symmetric(
                          vertical: 32.0,
                          horizontal: 8.0,
                        ),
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
