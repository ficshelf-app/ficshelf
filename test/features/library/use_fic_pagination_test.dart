import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/model/search_criteria.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/library/hooks/use_fic_pagination.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';

import '../../support/test_harness.dart';

void main() {
  late Database database;

  setUp(() {
    database = createInMemoryDatabase();
    getIt
      ..registerSingleton<Database>(database)
      ..registerSingleton<FicsDao>(database.ficsDao)
      ..registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await getIt.reset();
    await database.close();
  });

  testWidgets('a write reloads the loaded pages in place without resetting the list', (
    tester,
  ) async {
    for (var i = 0; i < 25; i++) {
      await database.ficsDao.createFic(createTestFicsCompanion(title: 'Fic $i'));
    }

    late PagingController<int, Fic> controller;
    await tester.pumpWidget(
      HookBuilder(
        builder: (context) {
          controller = useFicPagination(
            criteria: const SearchCriteria(),
            sortField: 'added_at',
            sortDirection: 'desc',
          ).pagingController;
          return const SizedBox();
        },
      ),
    );

    Future<void> settle() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
    }

    controller.fetchNextPage();
    await settle();
    controller.fetchNextPage();
    await settle();
    expect(controller.items, hasLength(25));

    final statuses = <PagingStatus>[];
    controller.addListener(() => statuses.add(controller.value.status));

    await tester.runAsync(() => database.ficsDao.createFic(createTestFicsCompanion(title: 'New')));
    await settle();

    expect(controller.items, hasLength(26));
    expect(statuses, isNot(contains(PagingStatus.loadingFirstPage)));
  });
}
