import 'dart:async';

import 'package:drift/drift.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/library/data/search_criteria.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

const _pageSize = 20;

class FicPaginationResult {
  const new({required this.pagingController, required this.shouldAnimateItems});
  final PagingController<int, Fic> pagingController;
  final ValueNotifier<bool> shouldAnimateItems;
}

FicPaginationResult useFicPagination({
  required SearchCriteria criteria,
  required String sortField,
  required String sortDirection,
  PagingState<int, Fic>? initialState,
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
      value: initialState,
      getNextPageKey: (state) => state.lastPageIsEmpty ? null : state.nextIntPageKey,
      fetchPage: (pageKey) {
        try {
          return db
              .searchFics(
                criteria: savedSearchCriteria.value,
                sortField: savedSortField.value,
                sortDirection: savedSortDirection.value,
                pageKey: pageKey,
                pageSize: _pageSize,
              )
              .get();
        } catch (e, stackTrace) {
          errorReporter.log(e, stackTrace);
          rethrow;
        }
      },
    ),
  );

  final debounceTimer = useRef<Timer?>(null);
  void scheduleRefresh() {
    debounceTimer.value?.cancel();
    debounceTimer.value = Timer(const Duration(milliseconds: 150), pagingController.refresh);
  }

  final hasSeenInitialCriteria = useRef(false);

  useEffect(
    () {
      if (!hasSeenInitialCriteria.value) {
        hasSeenInitialCriteria.value = true;
        return null;
      }
      scheduleRefresh();
      return null;
    },
    [
      criteria.query,
      criteria.ficStatus,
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
    return () => debounceTimer.value?.cancel();
  }, []);

  useEffect(() {
    final subscriptions = [
      db.tableUpdates(TableUpdateQuery.onTable(db.fics)).listen((_) => scheduleRefresh()),
      db.tableUpdates(TableUpdateQuery.onTable(db.ficShelves)).listen((_) => scheduleRefresh()),
    ];
    return () {
      for (final subscription in subscriptions) {
        subscription.cancel();
      }
    };
  }, [db]);

  final shouldAnimateItems = useValueNotifier(initialState == null);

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
