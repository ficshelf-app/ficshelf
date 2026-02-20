import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:flutter_debouncer/flutter_debouncer.dart';
import 'package:drift/drift.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:ficshelf/routes/fics/library/models/search_criteria.dart';

class FicPaginationResult {
  final PagingController<int, Fic> pagingController;
  final ValueNotifier<bool> shouldAnimateItems;

  const FicPaginationResult({required this.pagingController, required this.shouldAnimateItems});
}

FicPaginationResult useFicPagination({
  required SearchCriteria criteria,
  required String sortField,
  required String sortDirection,
}) {
  final db = getIt<FicsDao>();
  final errorReporter = getIt<ErrorReporter>();
  final context = useContext();

  final savedSearchCriteria = useRef(criteria);
  savedSearchCriteria.value = criteria;

  final savedSortField = useRef(sortField);
  savedSortField.value = sortField;

  final savedSortDirection = useRef(sortDirection);
  savedSortDirection.value = sortDirection;

  final pagingController = useMemoized(
    () => PagingController<int, Fic>(
      getNextPageKey: (state) => state.lastPageIsEmpty ? null : state.nextIntPageKey,
      fetchPage: (int pageKey) {
        try {
          return db
              .searchFics(
                criteria: savedSearchCriteria.value,
                sortField: savedSortField.value,
                sortDirection: savedSortDirection.value,
                pageKey: pageKey,
                pageSize: 20,
              )
              .get();
        } catch (e, stackTrace) {
          errorReporter.log(e, stackTrace);
          rethrow;
        }
      },
    ),
  );

  final debouncer = useMemoized(() => Debouncer(), []);

  useEffect(
    () {
      debouncer.debounce(
        duration: const Duration(milliseconds: 150),
        onDebounce: () {
          debugPrint("Refreshing fics due to param change");
          pagingController.refresh();
        },
      );
      return null;
    },
    [
      criteria.query,
      criteria.readStatus,
      criteria.ratingMin,
      criteria.addedAtFrom,
      criteria.addedAtTo,
      criteria.shelfId,
      criteria.wordsMin,
      criteria.wordsMax,
      sortField,
      sortDirection,
    ],
  );

  useEffect(() => pagingController.dispose, [pagingController]);

  useEffect(() {
    final sub = db.tableUpdates(TableUpdateQuery.onTable(db.fics)).listen((event) {
      debouncer.debounce(
        duration: const Duration(milliseconds: 150),
        onDebounce: () {
          debugPrint("Refreshing fics due to fic table update");
          pagingController.refresh();
        },
      );
    });
    return sub.cancel;
  }, [db]);

  useEffect(() {
    final sub = db.tableUpdates(TableUpdateQuery.onTable(db.ficShelves)).listen((event) {
      debouncer.debounce(
        duration: const Duration(milliseconds: 150),
        onDebounce: () {
          debugPrint("Refreshing fics due to fic_shelves table update");
          pagingController.refresh();
        },
      );
    });
    return sub.cancel;
  }, [db]);

  final shouldAnimateItems = useState(true);

  useEffect(() {
    Timer? disableTimer;
    void listener() {
      if (pagingController.value.status == .loadingFirstPage) {
        disableTimer?.cancel();
        disableTimer = null;
        shouldAnimateItems.value = true;
      } else if (pagingController.items?.isNotEmpty == true && shouldAnimateItems.value) {
        disableTimer ??= Timer(const Duration(seconds: 1), () {
          disableTimer = null;
          if (context.mounted) shouldAnimateItems.value = false;
        });
      }
    }

    pagingController.addListener(listener);
    return () {
      pagingController.removeListener(listener);
      disableTimer?.cancel();
    };
  }, [pagingController]);

  return FicPaginationResult(
    pagingController: pagingController,
    shouldAnimateItems: shouldAnimateItems,
  );
}
