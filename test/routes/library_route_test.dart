import 'package:drift/drift.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/models/read_status.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/fics/library/components/library_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';
import 'support/route_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await resetTestPreferences();
    CustomShimmer.disableShimmer = true;
    Animate.defaultDuration = .zero;
  });

  tearDown(() {
    CustomShimmer.disableShimmer = false;
    Animate.defaultDuration = const Duration(milliseconds: 300);
  });

  group('LibraryScreen', () {
    testWidgets('renders primary controls, active shelf metadata, and active filter count', (
      tester,
    ) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      final shelf = await deps.db.shelvesDao.createShelf(
        createTestShelfCompanion(
          id: const Value('shelf-1'),
          name: 'Favorites',
          color: const Value('red'),
          icon: const Value('favorite'),
        ),
      );
      final fic = await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-1',
          title: 'Library Fic',
          words: 2000,
          readStatus: .finished,
        ),
      );
      await deps.db.shelvesDao.assignFicToShelf(fic.id, shelf.id);

      await pumpRoute(
        tester,
        buildLibraryRouter(status: ReadStatus.finished.value, shelf: shelf.id, wordsMin: 1000),
      );

      expect(find.text('Favorites'), findsOneWidget);
      expect(find.byIcon(Icons.favorite), findsOneWidget);
      expect(find.text('Filters'), findsOneWidget);
      expect(find.text('Sort'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('shows empty and no-results indicators for the appropriate states', (tester) async {
      final emptyDeps = await registerWidgetRouteDeps();
      addTearDown(emptyDeps.dispose);

      await pumpRoute(tester, buildLibraryRouter(), settleFor: const Duration(milliseconds: 600));
      expect(find.text('Your library awaits!'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());

      final noResultsDeps = await registerWidgetRouteDeps();
      addTearDown(noResultsDeps.dispose);
      await noResultsDeps.db.ficsDao.createFic(
        createTestFicsCompanion(title: 'Existing Fic', author: 'Author'),
      );

      await pumpRoute(
        tester,
        buildLibraryRouter(q: 'missing-query'),
        settleFor: const Duration(milliseconds: 600),
      );

      expect(find.text('No matching fics!'), findsOneWidget);
    });

    testWidgets('navigates to details when a library item is tapped', (tester) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'fic-nav', title: 'Navigable Fic'),
      );

      final router = buildLibraryRouter();
      await pumpRoute(tester, router, settleFor: const Duration(milliseconds: 700));

      await tester.tap(find.byType(LibraryItem).first);
      await tester.pump(const Duration(milliseconds: 300));

      expect(router.current.name, DetailsRoute.name);
    });
  });
}
