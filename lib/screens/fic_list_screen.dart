import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/models/fic_doc.dart';
import 'package:fic_tracker/components/fic_list_item.dart';

// Enum for sorting options
enum FicSortBy { title, author, words, added, updated, finished }

class FicListScreen extends HookWidget {
  const FicListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    useAutomaticKeepAlive();
    final searchQuery = useState<String>('');
    final readStatusFilter = useState<String>('all');
    final sortBy = useState<FicSortBy>(FicSortBy.added);
    final sortOrder = useState<bool>(false);

    final loadedFics = useState<List<FicDoc>>([]);
    final lastDocument = useState<DocumentSnapshot?>(null);
    final hasMore = useState<bool>(true);
    final isLoadingMore = useState<bool>(false);

    final refreshTrigger = useState<int>(0);

    final _fetchFics = useCallback(
      (DocumentSnapshot? startAfterDoc) async {
        if (!hasMore.value || isLoadingMore.value) return;

        isLoadingMore.value = true;

        Query query = FirebaseFirestore.instance.collection('fics');

        // Apply sorting to the query for consistent pagination
        switch (sortBy.value) {
          case FicSortBy.title:
            query = query.orderBy('title', descending: sortOrder.value);
            break;
          case FicSortBy.author:
            query = query.orderBy('author', descending: sortOrder.value);
            break;
          case FicSortBy.words:
            query = query.orderBy('words', descending: !sortOrder.value);
            break;
          case FicSortBy.added:
            query = query.orderBy('added', descending: !sortOrder.value);
            break;
          case FicSortBy.updated:
            query = query.orderBy('updated', descending: !sortOrder.value);
            break;
          case FicSortBy.finished:
            query = query.orderBy('finished', descending: !sortOrder.value);
            break;
        }

        if (startAfterDoc != null) {
          query = query.startAfterDocument(startAfterDoc);
        }

        final querySnapshot = await query
            .limit(20)
            .get(); // Fetch 20 documents at a time

        if (querySnapshot.docs.isEmpty) {
          hasMore.value = false;
        } else {
          final newFics = querySnapshot.docs
              .map(
                (doc) =>
                    FicDoc.fromJson(doc.id, doc.data() as Map<String, dynamic>),
              )
              .toList();
          loadedFics.value = [...loadedFics.value, ...newFics];
          lastDocument.value = querySnapshot.docs.last;
          hasMore.value = querySnapshot.docs.length == 20;
        }
        isLoadingMore.value = false;
      },
      [
        hasMore,
        isLoadingMore,
        loadedFics,
        lastDocument,
        sortBy.value,
        sortOrder.value,
      ],
    );

    // Callback to reset state and re-fetch fics from the beginning
    final _resetAndFetchFics = useCallback(() async {
      loadedFics.value = [];
      lastDocument.value = null;
      hasMore.value = true;
      isLoadingMore.value = false; // Reset loading state
      await _fetchFics(null); // Await the fetch operation
    }, [_fetchFics, loadedFics, lastDocument, hasMore, isLoadingMore]);

    // Apply search, filter, and sort logic
    final filteredSortedFics = useMemoized(
      () {
        List<FicDoc> fics = loadedFics.value;

        // Apply search filter
        List<FicDoc> filteredFics = fics.where((fic) {
          final matchesSearch =
              searchQuery.value.isEmpty ||
              fic.title.toLowerCase().contains(
                searchQuery.value.toLowerCase(),
              ) ||
              fic.author.toLowerCase().contains(
                searchQuery.value.toLowerCase(),
              );

          final matchesReadStatus =
              readStatusFilter.value == 'all' ||
              fic.readStatus == readStatusFilter.value;

          return matchesSearch && matchesReadStatus;
        }).toList();

        // Apply client-side sorting for search/filter results
        filteredFics.sort((a, b) {
          int compareResult = 0;
          switch (sortBy.value) {
            case FicSortBy.title:
              compareResult = a.title.compareTo(b.title);
              break;
            case FicSortBy.author:
              compareResult = a.author.compareTo(b.author);
              break;
            case FicSortBy.words:
              compareResult = a.words.compareTo(b.words);
              break;
            case FicSortBy.added:
              compareResult = (a.added).compareTo(b.added);
              break;
            case FicSortBy.updated:
              compareResult = (a.updated ?? DateTime(0)).compareTo(
                b.updated ?? DateTime(0),
              );
              break;
            case FicSortBy.finished:
              compareResult = (a.finished ?? DateTime(0)).compareTo(
                b.finished ?? DateTime(0),
              );
              break;
          }
          return sortOrder.value ? compareResult : -compareResult;
        });

        return filteredFics;
      },
      [
        loadedFics.value,
        searchQuery.value,
        readStatusFilter.value,
        sortBy.value,
        sortOrder.value,
      ],
    );

    final searchController = useTextEditingController(text: searchQuery.value);
    final scrollController = useScrollController();

    // Effect to trigger initial fetch and re-fetch on filter/sort/refresh changes
    useEffect(
      () {
        _resetAndFetchFics();
        return null;
      },
      [
        sortBy.value,
        sortOrder.value,
        searchQuery.value,
        readStatusFilter.value,
        refreshTrigger.value,
        _resetAndFetchFics, // Added as a dependency
      ],
    );

    // Scroll listener for infinite scrolling
    useEffect(
      () {
        void onScroll() {
          if (scrollController.position.pixels >
                  scrollController.position.maxScrollExtent *
                      0.8 && // 80% of the way down
              !isLoadingMore.value &&
              hasMore.value) {
            _fetchFics(lastDocument.value);
          }
        }

        scrollController.addListener(onScroll);
        return () => scrollController.removeListener(onScroll);
      },
      [
        scrollController,
        isLoadingMore
            .value, // Keep this as a dependency to react to loading state changes
        hasMore.value,
        lastDocument.value,
        _fetchFics,
      ],
    );

    // Keep searchController and searchQuery.value in sync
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
                          value: FicSortBy.added,
                          child: Text('Date Added'),
                        ),
                        const PopupMenuItem<FicSortBy>(
                          value: FicSortBy.updated,
                          child: Text('Date Updated'),
                        ),
                      ],
                  icon: Icon(
                    Icons.sort,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
                IconButton(
                  icon: Icon(
                    sortOrder.value ? Icons.arrow_upward : Icons.arrow_downward,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                  onPressed: () {
                    sortOrder.value = !sortOrder.value;
                  },
                ),
              ],
              backgroundColor: context.primaryColor,
              foregroundColor: context.onPrimary,
              floating: true,
              pinned: true,
              expandedHeight: kToolbarHeight * 2 + 16,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'Fic List',
                  style: TextStyle(color: context.onPrimary),
                ).paddingStart(8),
                background: Container(color: context.primaryColor),
              ),
            ),
            SliverPersistentHeader(
              delegate: _SliverAppBarDelegate(
                minHeight: kToolbarHeight * 2 + 8,
                maxHeight: kToolbarHeight * 2 + 8,
                searchController: searchController,
                searchQuery: searchQuery.value,
                onSearchQueryChanged: (value) => searchQuery.value = value,
                readStatusFilter: readStatusFilter.value,
                onReadStatusFilterChanged: (value) =>
                    readStatusFilter.value = value,
              ),
              pinned: true,
            ),
            if (filteredSortedFics.isEmpty &&
                !isLoadingMore.value &&
                !hasMore.value)
              SliverFillRemaining(
                child: const Center(child: Text('No fics found.')),
              )
            else if (filteredSortedFics.isEmpty && isLoadingMore.value)
              SliverFillRemaining(child: nil)
            else
              SliverList.builder(
                itemCount: filteredSortedFics.length + (hasMore.value ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == filteredSortedFics.length) {
                    if (index % 20 != 0) return nil;

                    return const Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 32.0,
                        horizontal: 8.0,
                      ),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final ficDoc = filteredSortedFics[index];
                  return FicListItem(fic: ficDoc);
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate({
    required this.minHeight,
    required this.maxHeight,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchQueryChanged,
    required this.readStatusFilter,
    required this.onReadStatusFilterChanged,
  });

  final double minHeight;
  final double maxHeight;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchQueryChanged;
  final String readStatusFilter;
  final ValueChanged<String> onReadStatusFilterChanged;

  @override
  double get minExtent => minHeight;

  @override
  double get maxExtent => maxHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: context.primaryColor,
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 8,
        children: [
          TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: 'Search by title or author...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        onSearchQueryChanged("");
                        FocusScope.of(context).unfocus();
                      },
                    )
                  : null,
              border: OutlineInputBorder(
                borderRadius: .circular(10),
                borderSide: .none,
              ),
              filled: true,
              fillColor: context.surfaceContainerHighest,
            ),
            onChanged: onSearchQueryChanged,
          ),
          SegmentedButton(
            selected: {readStatusFilter},
            showSelectedIcon: false,
            onSelectionChanged: (Set<String> newSelection) {
              onReadStatusFilterChanged(newSelection.first);
            },
            style: SegmentedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: .circular(8)),
              backgroundColor: context.surface,
              visualDensity: .standard,
            ),
            segments: const [
              ButtonSegment(value: 'all', label: Text('All')),
              ButtonSegment(value: 'unread', label: Text('Unread')),
              ButtonSegment(value: 'in-progress', label: Text('Reading')),
              ButtonSegment(value: 'finished', label: Text('Finished')),
            ],
            emptySelectionAllowed: false,
            multiSelectionEnabled: false,
          ),
        ],
      ).paddingHorizontal(8),
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight;
  }
}
