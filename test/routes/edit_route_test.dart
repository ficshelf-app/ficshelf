import 'package:drift/drift.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/models/meta.dart';
import 'package:ficshelf/utils/settings.dart';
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

  group('EditScreen', () {
    testWidgets('creates a new fic from manual input', (tester) async {
      final deps = await registerBasicRouteDeps();
      addTearDown(deps.dispose);

      await pumpRoute(tester, buildEditRouter(), settleFor: const Duration(milliseconds: 600));

      await enterTextFieldAt(tester, 1, 'Manual Fic');
      await enterTextFieldAt(tester, 2, 'Manual Author');
      await enterTextFieldAt(tester, 4, '12345');
      await enterTextFieldAt(tester, 5, '12');

      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed!.call();
      await tester.pump(const Duration(milliseconds: 400));
      await settleFrames(tester);

      final saved = await deps.db.select(deps.db.fics).getSingle();
      expect(saved.title, 'Manual Fic');
      expect(saved.author, 'Manual Author');
      expect(saved.words, 12345);
      expect(saved.chapters, 12);
    });

    testWidgets('loads an existing fic and saves edits', (tester) async {
      final deps = await registerBasicRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'edit-fic',
          title: 'Old Title',
          author: 'Original Author',
          words: 5000,
          description: const Value('Original description'),
        ),
      );

      await pumpRoute(
        tester,
        buildEditRouter(ficId: 'edit-fic'),
        settleFor: const Duration(milliseconds: 700),
      );

      expect(textFieldValueAt(tester, 1), 'Old Title');
      await enterTextFieldAt(tester, 1, 'Updated Title');
      await enterTextFieldAt(tester, 6, 'Great reread');

      tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed!.call();
      await tester.pump(const Duration(milliseconds: 400));
      await settleFrames(tester);

      final updated = await deps.db.ficsDao.queryFic('edit-fic').getSingle();
      expect(updated.title, 'Updated Title');
      expect(updated.review, 'Great reread');
    });

    testWidgets('loads metadata from a source url and exposes refresh action', (tester) async {
      final deps = await registerBasicRouteDeps(
        ficHubService: FakeFicHubService(
          settings: Settings(),
          onFetchMetadata: (_) async => Meta(
            author: 'Fetched Author',
            chapters: 9,
            created: DateTime(2024, 1, 2),
            description: 'Fetched description',
            source: 'https://archiveofourown.org/works/321',
            status: 'complete',
            tags: ['Tag One', 'Tag Two'],
            title: 'Fetched Title',
            updated: DateTime(2024, 1, 3),
            words: 6789,
          ),
        ),
      );
      addTearDown(deps.dispose);

      await pumpRoute(
        tester,
        buildEditRouter(url: 'https://archiveofourown.org/works/321'),
        settleFor: const Duration(milliseconds: 700),
      );

      expect(textFieldValueAt(tester, 1), 'Fetched Title');
      expect(textFieldValueAt(tester, 2), 'Fetched Author');
      expect(textFieldValueAt(tester, 0), 'https://archiveofourown.org/works/321');
      expect(textFieldValueAt(tester, 4), '6,789');
      expect(find.text('Refresh from Source'), findsOneWidget);
    });

    testWidgets('shows manual entry fallback when metadata loading fails', (tester) async {
      final deps = await registerBasicRouteDeps(
        ficHubService: FakeFicHubService(
          settings: Settings(),
          onFetchMetadata: (_) async => throw Exception('fetch failed'),
        ),
      );
      addTearDown(deps.dispose);

      await pumpRoute(
        tester,
        buildEditRouter(url: 'https://archiveofourown.org/works/404'),
        settleFor: const Duration(milliseconds: 700),
      );

      expect(find.text('Enter Manually'), findsOneWidget);
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Enter Manually'))
          .onPressed!
          .call();
      await tester.pump(const Duration(milliseconds: 300));

      expect(textFieldValueAt(tester, 0), 'https://archiveofourown.org/works/404');
    });

    testWidgets('soft deletes an existing fic after confirmation', (tester) async {
      final deps = await registerBasicRouteDeps();
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'delete-fic',
          title: 'Delete Me',
          author: 'Cleanup Author',
          words: 2000,
        ),
      );

      await pumpRoute(
        tester,
        buildEditRouter(ficId: 'delete-fic'),
        settleFor: const Duration(milliseconds: 700),
      );

      tester
          .widget<IconButton>(find.widgetWithIcon(IconButton, Icons.delete_rounded))
          .onPressed!
          .call();
      await tester.pump();
      await tapPrimaryDialogAction(tester, 'Move to Trash');
      await tester.pump(const Duration(milliseconds: 400));

      final deleted = await deps.db.ficsDao.queryFic('delete-fic').getSingle();
      expect(deleted.isDeleted, true);
    });
  });
}
