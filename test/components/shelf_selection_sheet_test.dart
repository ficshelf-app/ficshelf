import 'package:drift/drift.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_helpers.dart';

void main() {
  late Database db;
  late ShelvesDao shelvesDao;

  setUp(() {
    db = createInMemoryDatabase();
    shelvesDao = db.shelvesDao;
    getIt.registerSingleton<Database>(db);
    getIt.registerSingleton<ShelvesDao>(shelvesDao);
  });

  tearDown(() async {
    await db.close();
    await getIt.reset();
  });

  testWidgets('ShelfSelectionSheet renders shelf cards with fic count', (tester) async {
    // Insert shelves into DB
    await db
        .into(db.shelves)
        .insert(
          createTestShelvesCompanion(
            id: const Value('1'),
            name: 'Shelf 1',
            description: const Value('First shelf'),
          ),
        );
    await db
        .into(db.shelves)
        .insert(
          createTestShelvesCompanion(
            id: const Value('2'),
            name: 'Shelf 2',
            description: const Value('Second shelf'),
          ),
        );

    // Add fics to shelf 1
    await db
        .into(db.ficShelves)
        .insert(const FicShelfCompanion(ficId: Value('fic-1'), shelfId: Value('1')));
    await db
        .into(db.ficShelves)
        .insert(const FicShelfCompanion(ficId: Value('fic-2'), shelfId: Value('1')));

    List<String>? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  result = await showModalBottomSheet<List<String>>(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => const ShelfSelectionSheet(initialSelectedShelfIds: []),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    // Verify shelf names are displayed
    expect(find.text('Shelf 1'), findsOneWidget);
    expect(find.text('Shelf 2'), findsOneWidget);

    // Verify fic counts are displayed
    expect(find.text('2 fics'), findsOneWidget);
    // Note: Favorites shelf is auto-created with 0 fics, so we expect multiple "0 fics"
    expect(find.text('0 fics'), findsWidgets);

    // Tap on Shelf 1 to select
    await tester.tap(find.text('Shelf 1').last);
    await tester.pumpAndSettle();

    // Confirm selection
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(result, contains('1'));
  });

  testWidgets('ShelfSelectionSheet shows description', (tester) async {
    await db
        .into(db.shelves)
        .insert(
          createTestShelvesCompanion(
            id: const Value('1'),
            name: 'Test Shelf',
            description: const Value('A test description'),
          ),
        );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  await showModalBottomSheet<List<String>>(
                    context: context,
                    isScrollControlled: true,
                    builder: (context) => const ShelfSelectionSheet(initialSelectedShelfIds: []),
                  );
                },
                child: const Text('Open'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('A test description'), findsOneWidget);

    // Close the bottom sheet to properly dispose streams
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
  });
}
