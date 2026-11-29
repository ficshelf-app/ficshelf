import 'package:drift/drift.dart' hide isNull;
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/database/shelves_dao.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/core/widgets/domain/shelf_selection_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_harness.dart';

void main() {
  late Database db;
  late ShelvesDao dao;

  setUp(() {
    db = createInMemoryDatabase();
    dao = db.shelvesDao;
    getIt.registerSingleton<ShelvesDao>(dao);
  });

  tearDown(() async {
    await getIt.reset();
    await db.close();
  });

  Future<void> pumpSheet(
    WidgetTester tester, {
    List<String> initialSelected = const [],
    bool allowMultiple = true,
  }) async {
    await tester.pumpWidget(
      M3ETheme(
        data: Themes.m3e,
        child: MaterialApp(
          home: Scaffold(
            body: ShelfSelectionSheet(
              initialSelectedShelfIds: initialSelected,
              onCreateShelf: (_) async => null,
              allowMultiple: allowMultiple,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('renders empty state when no shelves exist in the database', (tester) async {
    await pumpSheet(tester);

    expect(find.text('No shelves yet'), findsOneWidget);
    expect(find.text('Create first shelf'), findsOneWidget);
    expect(find.text('Select shelves'), findsOneWidget);
  });

  testWidgets('renders shelves list with names and fic counts', (tester) async {
    await dao.createShelf(
      createTestShelfCompanion(
        name: 'Favorites',
        color: const Value('red'),
        icon: const Value('favorite'),
      ),
    );
    await dao.createShelf(
      createTestShelfCompanion(
        name: 'Read Later',
        color: const Value('blue'),
        icon: const Value('bookmarks'),
      ),
    );

    await pumpSheet(tester);

    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Read Later'), findsOneWidget);
    expect(find.text('0 fics'), findsNWidgets(2));
    expect(find.text('2 of 2 shelves'), findsOneWidget);
  });

  testWidgets('multi-selection toggles items and updates count badge', (tester) async {
    final s1 = await dao.createShelf(
      createTestShelfCompanion(name: 'Favorites', color: const Value('red')),
    );
    await dao.createShelf(createTestShelfCompanion(name: 'To Read', color: const Value('blue')));

    await pumpSheet(tester, initialSelected: [s1.id]);

    expect(find.text('1'), findsOneWidget); // badge count
    expect(find.text('Save (1)'), findsOneWidget);

    // Tap second shelf
    await tester.tap(find.text('To Read'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('2'), findsOneWidget);
    expect(find.text('Save (2)'), findsOneWidget);

    // Tap first shelf to deselect
    await tester.tap(find.text('Favorites'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('1'), findsOneWidget);
    expect(find.text('Save (1)'), findsOneWidget);
  });

  testWidgets('single-selection mode allows selecting only one shelf at a time', (tester) async {
    final s1 = await dao.createShelf(
      createTestShelfCompanion(name: 'Favorites', color: const Value('red')),
    );
    await dao.createShelf(createTestShelfCompanion(name: 'To Read', color: const Value('blue')));

    await pumpSheet(tester, initialSelected: [s1.id], allowMultiple: false);

    expect(find.text('Filter by shelf'), findsOneWidget);
    expect(find.text('Apply filter'), findsOneWidget);

    // Tap second shelf - replaces selection
    await tester.tap(find.text('To Read'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('1'), findsOneWidget);

    // Tap second shelf again - deselects
    await tester.tap(find.text('To Read'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Show all fics'), findsOneWidget);
  });

  testWidgets('search filters shelves dynamically and displays empty search state', (tester) async {
    await dao.createShelf(createTestShelfCompanion(name: 'Fantasy', color: const Value('green')));
    await dao.createShelf(createTestShelfCompanion(name: 'Sci-Fi', color: const Value('purple')));

    await pumpSheet(tester);

    expect(find.text('Fantasy'), findsOneWidget);
    expect(find.text('Sci-Fi'), findsOneWidget);

    // Enter search query
    await tester.enterText(find.byType(M3ESearchBar), 'Sci');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300)); // wait for debounce

    expect(find.text('Sci-Fi'), findsOneWidget);
    expect(find.text('Fantasy'), findsNothing);

    // Enter search query with no match
    await tester.enterText(find.byType(M3ESearchBar), 'Mystery');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('No shelves matching "Mystery"'), findsOneWidget);
    expect(find.text('Clear search'), findsOneWidget);

    // Tap clear search
    await tester.tap(find.text('Clear search'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Fantasy'), findsOneWidget);
    expect(find.text('Sci-Fi'), findsOneWidget);
  });

  testWidgets('selectAll and clearAll work in multi-select mode', (tester) async {
    await dao.createShelf(createTestShelfCompanion(name: 'One', color: const Value('red')));
    await dao.createShelf(createTestShelfCompanion(name: 'Two', color: const Value('blue')));

    await pumpSheet(tester);

    expect(find.text('Select all'), findsOneWidget);

    await tester.tap(find.text('Select all'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Save (2)'), findsOneWidget);
    expect(find.text('Clear all'), findsOneWidget);

    await tester.tap(find.text('Clear all'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('Save selection'), findsOneWidget);
  });
}
