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

enum FicSortBy { title, author, words, addedAt, updatedAt, finishedAt }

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
    final sortBy = useState(FicSortBy.addedAt);
    final sortOrder = useState(false);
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
          Query query = client.from('fics').select().eq('user', user!.id);

          if (readStatusFilter.value != 'all') {
            query = query.eq('read_status', readStatusFilter.value);
          }

          final searchQueryValue = debouncedSearchQuery.value;
          if (searchQueryValue.isNotEmpty) {
            final searchLower = searchQueryValue.toLowerCase();

            query = query.or('''\
              title.ilike.$searchLower*,
              author.ilike.$searchLower*,
              description.ilike.$searchLower*,
              tags.cs.{$searchLower}
            ''');
          }

          var first = (startAfterDoc ?? -1) + 1;

          final returnedFics = await query
              .order(switch (sortBy.value) {
                .title => 'title',
                .author => 'author',
                .words => 'words',
                .addedAt => 'added_at',
                .updatedAt => 'updated_at',
                .finishedAt => 'finished_at',
              }, ascending: sortOrder.value)
              .range(first, first + 19);

          if (returnedFics.isEmpty) {
            hasMore.value = false;
          } else {
            final newFics = returnedFics
                .map((doc) => Fic.fromJson(doc))
                .toList();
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
        sortBy.value,
        sortOrder.value,
        debouncedSearchQuery.value,
        readStatusFilter.value,
      ],
    );

    final resetAndFetchFics = useCallback(() async {
      await fetchFics(null, reset: true);
    }, [fetchFics]);

    final searchController = useTextEditingController(text: searchQuery.value);
    final scrollController = useScrollController();

    final resetAllFilters = useCallback(() {
      searchQuery.value = '';
      debouncedSearchQuery.value = '';
      readStatusFilter.value = 'all';
      sortBy.value = FicSortBy.addedAt;
      sortOrder.value = false;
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
        sortBy.value,
        sortOrder.value,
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
              forceElevated: true,
              primary: true,
              backgroundColor: context.primary,
              foregroundColor: context.onPrimary,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'Fic List',
                  style: TextStyle(color: context.onPrimary),
                ),
                titlePadding: const EdgeInsets.only(
                  left: 8.0,
                  bottom: (kToolbarHeight + 4) * 2.125,
                ),
                background: Container(color: context.primary),
              ),
              actions: [
                PopupMenuButton<FicSortBy>(
                  initialValue: sortBy.value,
                  onSelected: (FicSortBy result) {
                    sortBy.value = result;
                  },
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<FicSortBy>>[
                        const PopupMenuItem<FicSortBy>(
                          value: FicSortBy.title,
                          child: Text('Title'),
                        ),
                        const PopupMenuItem<FicSortBy>(
                          value: FicSortBy.author,
                          child: Text('Author'),
                        ),
                        const PopupMenuItem<FicSortBy>(
                          value: FicSortBy.words,
                          child: Text('Words'),
                        ),
                        const PopupMenuItem<FicSortBy>(
                          value: FicSortBy.addedAt,
                          child: Text('Date Added'),
                        ),
                        const PopupMenuItem<FicSortBy>(
                          value: FicSortBy.updatedAt,
                          child: Text('Date Updated'),
                        ),
                      ],
                  icon: Icon(Icons.sort, color: context.onPrimary),
                ),
                IconButton(
                  icon: Icon(
                    sortOrder.value ? Icons.arrow_upward : Icons.arrow_downward,
                    color: context.onPrimary,
                  ),
                  onPressed: () {
                    sortOrder.value = !sortOrder.value;
                  },
                ),
              ],
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(kToolbarHeight * 2 + 4),
                child: Container(
                  color: context.primary,
                  height: kToolbarHeight * 2 + 4,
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
                          fillColor: Theme.of(context).brightness == .dark
                              ? context.surfaceVariant
                              : context.surface,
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
                          backgroundColor: Theme.of(context).brightness == .dark
                              ? context.surfaceVariant
                              : context.surface,
                          selectedBackgroundColor: context.primaryContainer,
                          visualDensity: .standard,
                        ),
                        onChanged: (value) => readStatusFilter.value = value!,
                      ),
                    ],
                  ).paddingHorizontal(8),
                ),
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
