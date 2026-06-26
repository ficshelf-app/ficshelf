import 'package:drift/drift.dart';
import 'package:dio/dio.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/services/metadata_service.dart';
import 'package:ficshelf/utils/settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/test_harness.dart';
import 'support/route_test_harness.dart';

class RecordingDownloadMetadataService extends MetadataService {
  final DownloadedFic downloadedFic;
  final String? saveResult;

  int downloadCalls = 0;
  int saveCalls = 0;
  DownloadedFic? lastSavedDownload;

  RecordingDownloadMetadataService({required this.downloadedFic, this.saveResult, required Settings settings, required Dio dio}) : super(settings, dio);

  @override
  Future<DownloadedFic> downloadFic(Uri uri) async {
    downloadCalls++;
    return downloadedFic;
  }

  @override
  Future<String?> saveDownloadedFic(DownloadedFic download) async {
    saveCalls++;
    lastSavedDownload = download;
    return saveResult;
  }
}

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

    testWidgets('shows save and share actions after a successful download', (tester) async {
      final metadataService = RecordingDownloadMetadataService(
        settings: Settings(),
        dio: Dio(),
        downloadedFic: DownloadedFic(
          bytes: .fromList([1, 2, 3, 4]),
          fileName: 'Detailed Fic - Author.epub',
        ),
      );
      final deps = await registerBasicRouteDeps(ficHubService: metadataService);
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-download',
          title: 'Downloadable Fic',
          source: const Value('https://archiveofourown.org/works/202'),
        ),
      );

      await pumpRoute(tester, buildDetailsRouter('fic-download'));

      final downloadButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Download eBook'),
      );
      downloadButton.onPressed!.call();
      await tester.pump();

      expect(metadataService.downloadCalls, 1);
      expect(find.text('Download ready'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
      expect(find.widgetWithText(TextButton, 'Share'), findsOneWidget);

      final shareButton = tester.widget<TextButton>(find.widgetWithText(TextButton, 'Share'));
      shareButton.onPressed!.call();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Share eBook'), findsOneWidget);
      expect(find.text('System Share'), findsOneWidget);
      expect(find.text('BookFusion'), findsOneWidget);
      expect(find.text('Configure API key'), findsOneWidget);

      await tester.pump(const Duration(seconds: 9));
    });

    testWidgets('save action persists a downloaded fic and shows the saved path', (tester) async {
      final metadataService = RecordingDownloadMetadataService(
        settings: Settings(),
        dio: Dio(),
        downloadedFic: DownloadedFic(
          bytes: .fromList([9, 8, 7]),
          fileName: 'Saved Fic - Author.epub',
        ),
        saveResult: '/tmp/saved-fic.epub',
      );
      final deps = await registerBasicRouteDeps(ficHubService: metadataService);
      addTearDown(deps.dispose);

      await deps.db.ficsDao.createFic(
        createTestFicsCompanion(
          id: 'fic-save',
          title: 'Saveable Fic',
          source: const Value('https://archiveofourown.org/works/303'),
        ),
      );

      await pumpRoute(tester, buildDetailsRouter('fic-save'));

      final downloadButton = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Download eBook'),
      );
      downloadButton.onPressed!.call();
      await tester.pump();
      final saveButton = tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'));
      saveButton.onPressed!.call();
      await tester.pump();

      expect(metadataService.saveCalls, 1);
      expect(metadataService.lastSavedDownload, isA<DownloadedFic>());
      expect(metadataService.lastSavedDownload?.fileName, 'Saved Fic - Author.epub');
      expect(find.text('Fic saved to /tmp/saved-fic.epub'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
    });
  });
}
