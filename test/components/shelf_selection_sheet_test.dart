import 'package:drift/drift.dart';
import 'package:ficshelf/components/shelf_selection_sheet.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/shelf_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

import '../helpers/test_helpers.dart';
import 'shelf_selection_sheet_test.mocks.dart';

@GenerateMocks([ShelfService])
void main() {
  late Database db;
  late MockShelfService mockShelfService;

  setUp(() {
    db = createInMemoryDatabase();
    mockShelfService = MockShelfService();
    getIt.registerSingleton<ShelfService>(mockShelfService);
  });

  tearDown(() async {
    await db.close();
    await getIt.reset();
  });

  testWidgets('ShelfSelectionSheet renders and allows selection', (tester) async {
    final _ = createTestShelf(id: '1', name: 'Shelf 1');
    final _ = createTestShelf(id: '2', name: 'Shelf 2');

    when(
      mockShelfService.watchShelves(),
    ).thenAnswer((_) => db.select(db.shelves)..where((t) => t.id.isIn(['1', '2'])));

    // Insert into DB so stream has data
    await db
        .into(db.shelves)
        .insert(createTestShelvesCompanion(id: const Value('1'), name: 'Shelf 1'));
    await db
        .into(db.shelves)
        .insert(createTestShelvesCompanion(id: const Value('2'), name: 'Shelf 2'));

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

    expect(find.text('Shelf 1'), findsOneWidget);
    expect(find.text('Shelf 2'), findsOneWidget);

    await tester.tap(find.text('Shelf 1').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(result, contains('1'));
  });
}
