import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fic_tracker/models/fic_doc.dart';
import 'package:fic_tracker/components/fic_list_item.dart';

// Enum for sorting options
enum FicSortBy { title, author, words, added, updated }

class FicListScreen extends HookWidget {
  const FicListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // State for search, filter, and sort options
    final searchQuery = useState<String>('');
    final readStatusFilter = useState<String>('all');
    final sortBy = useState<FicSortBy>(FicSortBy.added);
    final sortOrder = useState<bool>(
      true,
    ); // true for ascending, false for descending

    // Fetch all fics from Firestore
    final allFicsFuture = useMemoized(() {
      return FirebaseFirestore.instance.collection('fics').get();
    }, []);

    final allFicsSnapshot = useFuture(allFicsFuture);

    // Apply search, filter, and sort logic
    final filteredSortedFics = useMemoized(
      () {
        if (!allFicsSnapshot.hasData) {
          return <FicDoc>[];
        }

        List<FicDoc> fics = allFicsSnapshot.data!.docs
            .map((doc) => FicDoc.fromJson(doc.id, doc.data()))
            .toList();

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

        // Apply sorting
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
          }
          return sortOrder.value ? compareResult : -compareResult;
        });

        return filteredFics;
      },
      [
        allFicsSnapshot.data,
        searchQuery.value,
        readStatusFilter.value,
        sortBy.value,
        sortOrder.value,
      ],
    );

    final searchController = useTextEditingController(text: searchQuery.value);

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
      appBar: AppBar(
        title: const Text('Fic List'),
        actions: [
          PopupMenuButton<FicSortBy>(
            initialValue: sortBy.value,
            onSelected: (FicSortBy result) {
              sortBy.value = result;
            },
            itemBuilder: (BuildContext context) => <PopupMenuEntry<FicSortBy>>[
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
            icon: const Icon(Icons.sort),
          ),
          IconButton(
            icon: Icon(
              sortOrder.value ? Icons.arrow_upward : Icons.arrow_downward,
            ),
            onPressed: () {
              sortOrder.value = !sortOrder.value;
            },
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(
            kToolbarHeight * 2,
          ), // Height for search bar and filters
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: TextField(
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
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surfaceVariant,
                  ),
                  onChanged: (value) {
                    searchQuery.value = value;
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                child: SegmentedButton<String>(
                  selected: {readStatusFilter.value},
                  onSelectionChanged: (Set<String> newSelection) {
                    readStatusFilter.value = newSelection.first;
                  },
                  segments: const [
                    ButtonSegment(value: 'all', label: Text('All')),
                    ButtonSegment(value: 'unread', label: Text('Unread')),
                    ButtonSegment(value: 'in-progress', label: Text('Reading')),
                    ButtonSegment(value: 'finished', label: Text('Finished')),
                  ],
                  emptySelectionAllowed: false,
                  multiSelectionEnabled: false,
                ),
              ),
            ],
          ),
        ),
      ),
      body: allFicsSnapshot.connectionState == ConnectionState.waiting
          ? const Center(child: CircularProgressIndicator())
          : allFicsSnapshot.hasError
          ? Center(child: Text('Error: ${allFicsSnapshot.error}'))
          : filteredSortedFics.isEmpty
          ? const Center(child: Text('No fics found.'))
          : ListView.builder(
              itemCount: filteredSortedFics.length,
              itemBuilder: (context, index) {
                final ficDoc = filteredSortedFics[index];
                return FicListItem(fic: ficDoc);
              },
            ),
    );
  }
}
