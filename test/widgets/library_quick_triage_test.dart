import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/model/fic_status.dart';
import 'package:ficshelf/core/model/read_status.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/core/widgets/custom_shimmer.dart';
import 'package:ficshelf/core/widgets/domain/chapter_step_buttons.dart';
import 'package:ficshelf/core/widgets/fields/star_rating_form_field.dart';
import 'package:ficshelf/features/library/widgets/library_item.dart';
import 'package:ficshelf/features/library/widgets/library_quick_triage.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_harness.dart';

void main() {
  setUp(() => CustomShimmer.disableShimmer = true);
  tearDown(() async {
    CustomShimmer.disableShimmer = false;
    await getIt.reset();
  });

  Fic buildRichFic({
    String id = 'fic-triage',
    ReadStatus readStatus = ReadStatus.reading,
    int? readChapter = 5,
    int? rating = 9,
  }) => createTestFic(
    id: id,
    title: 'Shadows Over Camelot',
    author: 'Merlin',
    words: 42000,
    chapters: 12,
    readChapter: readChapter,
    status: FicStatus.ongoing,
    readStatus: readStatus,
    rating: rating,
    source: 'https://www.archiveofourown.org/works/12345',
    tags: jsonEncode(['Angst', 'Slow Burn', 'Found Family']),
    description: 'A long-form retelling with plenty of detail so the expanded editorial glance reveals far more synopsis than the compact list row.',
  );

  Future<Database> setupDatabaseWithFic(Fic fic, {bool assignShelf = false}) async {
    final db = createInMemoryDatabase();
    getIt
      ..registerSingleton<FicsDao>(db.ficsDao)
      ..registerSingleton<ShelvesDao>(db.shelvesDao)
      ..registerSingleton<ErrorReporter>(ErrorReporter());

    await db.into(db.fics).insert(fic.toCompanion(false));
    if (assignShelf) {
      await db
          .into(db.shelves)
          .insert(createTestShelfCompanion(id: const Value('shelf-1'), name: 'Favorites'));
      await db.shelvesDao.setFicShelves(fic.id, ['shelf-1']);
    }
    return db;
  }

  Future<void> pumpTriageHost(
    WidgetTester tester, {
    required Fic fic,
    VoidCallback? onOpenDetails,
    QuickTriageActions actions = const QuickTriageActions(),
    bool disableAnimations = false,
  }) async {
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: disableAnimations),
            child: Builder(
              builder: (context) {
                final cardKey = GlobalKey();
                return Scaffold(
                  body: Center(
                    child: KeyedSubtree(
                      key: cardKey,
                      child: M3ECard(
                        onPressed: () {},
                        onLongPress: () => showLibraryQuickTriage(
                          context,
                          fic: fic,
                          sourceKey: cardKey,
                          onOpenDetails: onOpenDetails,
                          actions: actions,
                        ),
                        child: Text(fic.title),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('long-press opens editorial preview and action dock callbacks', (tester) async {
    var openCount = 0;
    var shelfTapped = 0;
    final fic = buildRichFic();

    await pumpTriageHost(
      tester,
      fic: fic,
      onOpenDetails: () => openCount++,
      actions: QuickTriageActions(
        onManageShelves: (_, _) async => shelfTapped++,
        onMoveToTrash: (_) {},
      ),
    );

    await tester.longPress(find.text(fic.title));
    await tester.pumpAndSettle();

    final previewCard = find.byKey(const ValueKey('library_quick_triage_preview'));
    expect(previewCard, findsOneWidget);
    expect(find.textContaining('42K words'), findsOneWidget);
    expect(find.textContaining('left'), findsOneWidget);
    expect(find.text('Shelves'), findsOneWidget);
    expect(find.bySemanticsLabel('Move to trash'), findsOneWidget);

    await tester.tap(find.text('Shelves'));
    await tester.pumpAndSettle();

    expect(shelfTapped, 1);
    expect(openCount, 0);
    expect(previewCard, findsNothing);
  });

  testWidgets('tapping editorial preview opens details and system back pops only overlay', (
    tester,
  ) async {
    var openCount = 0;
    final fic = buildRichFic();

    await pumpTriageHost(tester, fic: fic, onOpenDetails: () => openCount++);

    await tester.longPress(find.text(fic.title));
    await tester.pumpAndSettle();
    final previewCard = find.byKey(const ValueKey('library_quick_triage_preview'));
    expect(previewCard, findsOneWidget);

    final popped = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(popped, isTrue);
    expect(previewCard, findsNothing);
    expect(find.text(fic.title), findsOneWidget);
    expect(openCount, 0);

    await tester.longPress(find.text(fic.title));
    await tester.pumpAndSettle();
    await tester.tap(previewCard);
    await tester.pumpAndSettle();
    expect(openCount, 1);
    expect(previewCard, findsNothing);
  });

  testWidgets('quick reading controls start reading and step chapters live', (tester) async {
    final fic = buildRichFic(readStatus: ReadStatus.unread, readChapter: null, rating: null);
    final db = await setupDatabaseWithFic(fic, assignShelf: true);
    addTearDown(db.close);

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: LibraryItem(fic: fic, position: .single),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.longPress(find.byType(LibraryItem));
    await tester.pumpAndSettle();

    expect(find.text('Start reading'), findsOneWidget);
    expect(find.text('Shelves (1)'), findsOneWidget);
    expect(find.bySemanticsLabel('Download EPUB'), findsOneWidget);

    await tester.tap(find.text('Start reading'));
    await tester.pumpAndSettle();

    expect(find.byType(ChapterStepButtons), findsOneWidget);
    var saved = await db.ficsDao.queryFic(fic.id).getSingle();
    expect(saved.readStatus, ReadStatus.reading);

    await tester.tap(find.bySemanticsLabel('Next chapter'));
    await tester.pumpAndSettle();

    saved = await db.ficsDao.queryFic(fic.id).getSingle();
    expect(saved.readChapter, 2);
  });

  testWidgets('finished fic exposes rating controls and LibraryItem trash supports Undo', (
    tester,
  ) async {
    final fic = buildRichFic(readStatus: ReadStatus.finished, readChapter: 12, rating: 8);
    final db = await setupDatabaseWithFic(fic);
    addTearDown(db.close);

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: LibraryItem(fic: fic, position: .single),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.longPress(find.byType(LibraryItem));
    await tester.pumpAndSettle();

    expect(find.byType(StarRatingFormField), findsOneWidget);
    expect(find.text('Re-read'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Move to trash'));
    await tester.pumpAndSettle();

    var row = await db.ficsDao.queryFic(fic.id).getSingle();
    expect(row.isDeleted, isTrue);
    expect(find.text('Undo'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    row = await db.ficsDao.queryFic(fic.id).getSingle();
    expect(row.isDeleted, isFalse);
  });

  testWidgets('reduced motion settles immediately without BackdropFilter', (tester) async {
    final fic = buildRichFic();

    await pumpTriageHost(
      tester,
      fic: fic,
      disableAnimations: true,
      actions: QuickTriageActions(onEdit: (_) {}),
    );

    await tester.longPress(find.text(fic.title));
    await tester.pump();

    expect(find.byKey(const ValueKey('library_quick_triage_preview')), findsOneWidget);
    expect(find.bySemanticsLabel('Edit details'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('anchors directly over top item and shifts bottom item up then back on dismiss', (
    tester,
  ) async {
    final fic = buildRichFic();
    final topKey = GlobalKey();
    final bottomKey = GlobalKey();

    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Stack(
                children: [
                  Positioned(
                    top: 40,
                    left: 16,
                    right: 16,
                    child: KeyedSubtree(
                      key: topKey,
                      child: M3ECard(
                        onPressed: () {},
                        onLongPress: () => showLibraryQuickTriage(
                          context,
                          fic: fic,
                          sourceKey: topKey,
                          actions: QuickTriageActions(onEdit: (_) {}),
                        ),
                        child: const Text('Top fic'),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 500,
                    left: 16,
                    right: 16,
                    child: KeyedSubtree(
                      key: bottomKey,
                      child: M3ECard(
                        onPressed: () {},
                        onLongPress: () => showLibraryQuickTriage(
                          context,
                          fic: fic,
                          sourceKey: bottomKey,
                          actions: QuickTriageActions(onEdit: (_) {}),
                        ),
                        child: const Text('Bottom fic'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final previewCard = find.byKey(const ValueKey('library_quick_triage_preview'));

    await tester.longPress(find.text('Top fic'));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(previewCard).dx, closeTo(16, 1));
    expect(tester.getTopLeft(previewCard).dy, closeTo(40, 1));
    expect(tester.getSize(previewCard).width, closeTo(tester.getSize(find.byKey(topKey)).width, 1));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(previewCard, findsNothing);

    await tester.longPress(find.text('Bottom fic'));
    await tester.pumpAndSettle();
    final shiftedTop = tester.getTopLeft(previewCard).dy;
    expect(shiftedTop, lessThan(500));
    expect(tester.getBottomRight(find.bySemanticsLabel('Edit details')).dy, lessThanOrEqualTo(600));

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    expect(tester.getTopLeft(previewCard).dy, greaterThan(shiftedTop));

    await tester.pumpAndSettle();
    expect(previewCard, findsNothing);
  });
}
