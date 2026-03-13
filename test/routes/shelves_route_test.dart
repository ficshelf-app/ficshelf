import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/router.gr.dart';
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

  group('ShelvesScreen', () {
    testWidgets('shows the empty state when no shelves exist', (tester) async {
      final deps = await registerBasicRouteDeps();
      addTearDown(deps.dispose);

      await pumpRoute(tester, buildShelvesRouter(), settleFor: const Duration(milliseconds: 600));

      expect(find.text('No shelves yet'), findsOneWidget);
    });

    testWidgets('creates, edits, deletes, and navigates from shelf cards', (tester) async {
      final deps = await registerBasicRouteDeps();
      addTearDown(deps.dispose);

      final router = buildShelvesRouter();
      await pumpRoute(tester, router, settleFor: const Duration(milliseconds: 600));

      await tester.tap(find.byTooltip('Add Shelf'));
      await tester.pump();
      await enterTextFieldAt(tester, 0, 'Favorites');
      await tapPrimaryDialogAction(tester, 'Create Shelf');
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Favorites'), findsOneWidget);

      final shelf = await deps.db.shelvesDao.getAllShelves().getSingle();
      final fic = await deps.db.ficsDao.createFic(
        createTestFicsCompanion(id: 'shelf-fic', title: 'Shelf Fic'),
      );
      await deps.db.shelvesDao.assignFicToShelf(fic.id, shelf.id);
      await tester.pump(const Duration(milliseconds: 400));

      await tester.tap(find.byTooltip('Edit shelf'));
      await tester.pump();
      await enterTextFieldAt(tester, 0, 'Favorites Updated');
      await tapPrimaryDialogAction(tester, 'Save Changes');
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Favorites Updated'), findsOneWidget);

      final updatedShelf = await deps.db.shelvesDao.getAllShelves().getSingle();
      await tester.tap(find.text('Favorites Updated'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(router.current.name, LibraryRoute.name);
      expect(router.current.queryParams.optString('shelf'), updatedShelf.id);

      await pumpRoute(tester, buildShelvesRouter(), settleFor: const Duration(milliseconds: 600));

      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.edit_rounded).last)
          .onPressed!
          .call();
      await tester.pump();
      tester
          .widget<FilledButton>(find.widgetWithIcon(FilledButton, Icons.delete_forever_rounded))
          .onPressed!
          .call();
      await tester.pump();
      await tapPrimaryDialogAction(tester, 'Delete');
      await tester.pump(const Duration(milliseconds: 400));
      await settleFrames(tester);

      expect(await deps.db.shelvesDao.getAllShelves().get(), isEmpty);
    });
  });
}
