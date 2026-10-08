import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/features/details/widgets/details_sliver_hero.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_harness.dart';

void main() {
  late Database db;

  setUp(() {
    db = createInMemoryDatabase();
    getIt.registerSingleton<FicsDao>(db.ficsDao);
    getIt.registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  testWidgets('DetailsSliverHero renders fic title, author, and back button', (tester) async {
    final fic = createTestFic(title: 'The Great Adventure', author: 'Jane Doe');

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                DetailsSliverHero(
                  isLoading: false,
                  fic: fic,
                  shelves: const [],
                  manageShelves: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text('The Great Adventure'), findsWidgets);
    expect(find.text('Jane Doe'), findsWidgets);
    expect(find.byType(M3EIconButton), findsWidgets);
  });

  testWidgets('DetailsSliverHero does not overflow when scrolling and collapsing', (tester) async {
    final fic = createTestFic(
      title: 'A Very Long Story Title That Takes Multiple Lines In The Header',
      author: 'A Distinguished Author Name',
    );

    final scrollController = ScrollController();

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: CustomScrollView(
              controller: scrollController,
              slivers: [
                DetailsSliverHero(
                  isLoading: false,
                  fic: fic,
                  shelves: const [],
                  manageShelves: () {},
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 1200)),
              ],
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);

    for (final offset in [20.0, 40.0, 60.0, 80.0, 100.0, 130.0, 160.0, 200.0, 240.0, 270.0]) {
      scrollController.jumpTo(offset);
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
