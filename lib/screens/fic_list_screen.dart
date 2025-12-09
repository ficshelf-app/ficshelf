import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fic_tracker/components/single_select_button.dart';
import 'package:fic_tracker/models/refresh_required.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:fic_tracker/components/fic_list_item.dart';

enum FicSortBy { title, author, words, added, updated, finished }

class FicListScreen extends HookWidget {
  const FicListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // useAutomaticKeepAlive();
    final searchQuery = useState<String>('');
    final debouncedSearchQuery = useState<String>('');
    useEffect(() {
      final timer = Timer(const Duration(milliseconds: 500), () {
        debouncedSearchQuery.value = searchQuery.value;
      });
      return timer.cancel;
    }, [searchQuery.value]);
    final readStatusFilter = useState<String>('all');
    final sortBy = useState<FicSortBy>(FicSortBy.added);
    final sortOrder = useState<bool>(false);

    final loadedFics = useState<List<Fic>>([]);
    final lastDocument = useState<DocumentSnapshot?>(null);
    final hasMore = useState<bool>(true);
    final isLoadingMore = useState<bool>(false);

    final refreshTrigger = useRefreshTrigger();

    final _fetchFics = useCallback(
      (DocumentSnapshot? startAfterDoc) async {
        if (!hasMore.value || isLoadingMore.value) return;

        isLoadingMore.value = true;

        Query query = FirebaseFirestore.instance.collection('fics');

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

        final querySnapshot = await query.limit(20).get();

        if (querySnapshot.docs.isEmpty) {
          hasMore.value = false;
        } else {
          final newFics = querySnapshot.docs
              .map(
                (doc) =>
                    Fic.fromJson(doc.id, doc.data() as Map<String, dynamic>),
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

    final _resetAndFetchFics = useCallback(() async {
      loadedFics.value = [];
      lastDocument.value = null;
      hasMore.value = true;
      isLoadingMore.value = false;
      await _fetchFics(null);
    }, [_fetchFics, loadedFics, lastDocument, hasMore, isLoadingMore]);

    final filteredSortedFics = useMemoized(
      () {
        List<Fic> fics = loadedFics.value;

        final lowercasedQuery = debouncedSearchQuery.value.toLowerCase();

        List<Fic> filteredFics = fics.where((fic) {
          final matchesSearch =
              debouncedSearchQuery.value.isEmpty ||
              fic.title.toLowerCase().contains(lowercasedQuery) ||
              fic.author.toLowerCase().contains(lowercasedQuery);

          final matchesReadStatus =
              readStatusFilter.value == 'all' ||
              fic.readStatus == readStatusFilter.value;

          return matchesSearch && matchesReadStatus;
        }).toList();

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
        debouncedSearchQuery.value,
        readStatusFilter.value,
        sortBy.value,
        sortOrder.value,
      ],
    );

    final searchController = useTextEditingController(text: searchQuery.value);
    final scrollController = useScrollController();

    useEffect(
      () {
        _resetAndFetchFics();
        return null;
      },
      [
        sortBy.value,
        sortOrder.value,
        debouncedSearchQuery.value,
        readStatusFilter.value,
        refreshTrigger.value,
        _resetAndFetchFics,
      ],
    );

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
        isLoadingMore.value,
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
              scrolledUnderElevation: 0,
              pinned: true,
              backgroundColor: context.primaryColor,
              foregroundColor: context.onPrimary,
              expandedHeight: kToolbarHeight * 2 + 16,
              flexibleSpace: FlexibleSpaceBar(
                title: Text(
                  'Fic List',
                  style: TextStyle(color: context.onPrimary),
                ).paddingStart(8),
                background: Container(color: context.primaryColor),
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
            ),
            SliverPersistentHeader(
              pinned: true,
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
            ),
            if (isLoadingMore.value && filteredSortedFics.isEmpty)
              SliverFillRemaining(
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filteredSortedFics.isEmpty && !isLoadingMore.value)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.bookmark_add_outlined,
                        size: 120,
                        color: context.primaryColor.withAlpha(128),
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
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: filteredSortedFics.length + (hasMore.value ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == filteredSortedFics.length) {
                    if (hasMore.value) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(
                          vertical: 32.0,
                          horizontal: 8.0,
                        ),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    } else {
                      return nil;
                    }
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
              fillColor: context.surface,
            ),
            onChanged: onSearchQueryChanged,
          ),
          SingleSelectButton(
            selected: readStatusFilter,
            showSelectedIcon: false,
            options: {
              "all": "All",
              "unread": "Unread",
              "reading": "Reading",
              "finished": "Finished",
            },
            style: SegmentedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: .circular(8)),
              backgroundColor: context.surface,
              visualDensity: .standard,
            ),
            onChanged: (newSelection) {
              onReadStatusFilterChanged(newSelection!);
            },
          ),
        ],
      ).paddingHorizontal(8),
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return maxHeight != oldDelegate.maxHeight ||
        minHeight != oldDelegate.minHeight ||
        searchQuery != oldDelegate.searchQuery ||
        readStatusFilter != oldDelegate.readStatusFilter;
  }
}
