import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/features/library/data/library_query.dart';
import 'package:ficshelf/injector.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

typedef LibrarySnapshot = ({PagingState<int, Fic> paging, double scrollOffset});

class LibraryMemory {
  LibraryMemory() {
    final db = getIt<FicsDao>();
    db.tableUpdates(TableUpdateQuery.onTable(db.fics)).listen((_) => _paging = null);
    db.tableUpdates(TableUpdateQuery.onTable(db.ficShelves)).listen((_) => _paging = null);
  }

  LibraryQuery query = const LibraryQuery();
  double scrollOffset = 0;
  PagingState<int, Fic>? _paging;

  set paging(PagingState<int, Fic> state) => _paging = state.copyWith(isLoading: false);

  LibrarySnapshot? snapshotFor(LibraryQuery requested) {
    final paging = _paging;
    if (paging == null || requested != query) return null;
    return (paging: paging, scrollOffset: scrollOffset);
  }
}

final libraryMemory = LibraryMemory();
