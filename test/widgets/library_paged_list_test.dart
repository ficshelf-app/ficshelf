import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/refresh_dao.dart';
import 'package:ficshelf/core/theme/themes.dart';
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
    db = createInMemoryDatabase();
    getIt.registerSingleton<RefreshDao>(db.refreshDao);
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  testWidgets('Try again refetches without clearing filters', (tester) async {
    var fetchCount = 0;
    var clearFiltersCount = 0;
    final controller = PagingController<int, Fic>(
      getNextPageKey: (state) => state.lastPageIsEmpty ? null : state.nextIntPageKey,
      fetchPage: (_) async {
        fetchCount++;
        if (fetchCount == 1) throw Exception('offline');
        return const [];
      },
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                LibraryPagedList(
                  pagingController: controller,
                  shouldAnimateItems: ValueNotifier(false),
                  isDefault: true,
                  onClearFilters: () => clearFiltersCount++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text("Couldn't load your library"), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();

    expect(fetchCount, 2);
    expect(clearFiltersCount, 0);
    expect(find.text('Your library awaits'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));
  });
}
