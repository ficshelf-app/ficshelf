import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/features/library/widgets/library_indicators.dart';
import 'package:ficshelf/features/library/widgets/library_paged_list.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_harness.dart';

void main() {
  late Database db;

  setUp(() {
    CustomShimmer.disableShimmer = true;
    db = createInMemoryDatabase();
    getIt.registerSingleton<RefreshDao>(db.refreshDao);
  });

  tearDown(() async {
    CustomShimmer.disableShimmer = false;
    await getIt.reset();
    await db.close();
  });

  Future<void> pump(
    WidgetTester tester,
    PagingController<int, Fic> controller, {
    required VoidCallback onClearFilters,
  }) async {
    final shouldAnimateItems = ValueNotifier(false);
    addTearDown(shouldAnimateItems.dispose);
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                LibraryPagedList(
                  pagingController: controller,
                  shouldAnimateItems: shouldAnimateItems,
                  isDefault: false,
                  onClearFilters: onClearFilters,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  PagingController<int, Fic> controllerFor(Future<List<Fic>> Function(int page) fetchPage) {
    final controller = PagingController<int, Fic>(
      getNextPageKey: (state) => state.lastPageIsEmpty ? null : state.nextIntPageKey,
      fetchPage: fetchPage,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  testWidgets('first-page Try again refetches and keeps filters', (tester) async {
    var fetchCount = 0;
    var clearFiltersCount = 0;
    final controller = controllerFor((_) async {
      fetchCount++;
      if (fetchCount == 1) throw Exception('offline');
      return const [];
    });

    await pump(tester, controller, onClearFilters: () => clearFiltersCount++);
    expect(find.text("Couldn't load your library"), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();

    expect(fetchCount, 2);
    expect(clearFiltersCount, 0);
    expect(find.byType(LibraryNoResultsIndicator), findsOneWidget);

    await tester.tap(find.text('Clear filters'));
    await tester.pump();
    expect(clearFiltersCount, 1);

    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('next-page Try again refetches only the failed page', (tester) async {
    final fetchedPages = <int>[];
    var clearFiltersCount = 0;
    final controller = controllerFor((page) async {
      fetchedPages.add(page);
      if (page == 1) return [createTestFic(id: 'fic-1')];
      if (fetchedPages.where((p) => p == 2).length == 1) throw Exception('offline');
      return const [];
    });

    await pump(tester, controller, onClearFilters: () => clearFiltersCount++);
    await tester.pump();
    expect(fetchedPages, [1, 2]);
    expect(find.text("Couldn't load your library"), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();

    expect(fetchedPages, [1, 2, 2]);
    expect(clearFiltersCount, 0);

    await tester.pump(const Duration(seconds: 1));
  });
}
