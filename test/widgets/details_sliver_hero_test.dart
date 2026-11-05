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
    getIt
      ..registerSingleton<FicsDao>(db.ficsDao)
      ..registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  testWidgets('DetailsSliverHero renders fic details and collapses on scroll', (tester) async {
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
                  onOpenSource: (_) async {},
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 1200)),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text(fic.title), findsWidgets);
    expect(find.text(fic.author), findsWidgets);
    expect(find.byType(M3EIconButton), findsWidgets);
    expect(tester.takeException(), isNull);

    scrollController.jumpTo(270);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
