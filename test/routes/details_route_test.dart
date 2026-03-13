import 'package:drift/drift.dart';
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

  group('DetailsScreen', () {
    testWidgets('shows the loaded state with download action when a source exists', (tester) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-details',
          title: 'Detailed Fic',
          description: const Value('A long summary'),
          source: const Value('https://archiveofourown.org/works/99'),
          tags: '["tag-one"]',
        ),
      );

      final router = buildDetailsRouter('fic-details');
      await pumpRoute(tester, router, settleFor: const Duration(milliseconds: 800));

      expect(find.text('Detailed Fic'), findsWidgets);
      expect(find.text('Download eBook'), findsOneWidget);
    });

    testWidgets('hides download when there is no source', (tester) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-no-source',
          title: 'Local Only Fic',
          description: const Value('No source'),
        ),
      );

      await pumpRoute(
        tester,
        buildDetailsRouter('fic-no-source'),
        settleFor: const Duration(milliseconds: 700),
      );

      expect(find.text('Local Only Fic'), findsWidgets);
      expect(find.text('Download eBook'), findsNothing);
    });

    testWidgets('navigates from tag chips to library and from edit action to edit screen', (
      tester,
    ) async {
      final deps = await registerWidgetRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-tags',
          title: 'Tagged Fic',
          description: const Value('Has tags'),
          source: const Value('https://archiveofourown.org/works/101'),
          tags: '["tag-one","tag-two"]',
        ),
      );

      final router = buildDetailsRouter('fic-tags');
      await pumpRoute(tester, router, settleFor: const Duration(milliseconds: 700));

      final tagChip = find.ancestor(of: find.text('tag-one'), matching: find.byType(ActionChip));
      await tester.ensureVisible(tagChip);
      await tester.tap(tagChip);
      await tester.pump(const Duration(milliseconds: 300));
      expect(router.current.name, LibraryRoute.name);
      expect(router.current.queryParams.optString('q'), 'tag-one');

      final editRouter = buildDetailsRouter('fic-tags');
      await pumpRoute(tester, editRouter, settleFor: const Duration(milliseconds: 700));

      final editButton = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Edit'));
      editButton.onPressed!.call();
      await tester.pump(const Duration(milliseconds: 300));
      expect(editRouter.current.name, EditRoute.name);
    });
  });
}
