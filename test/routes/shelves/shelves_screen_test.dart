import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/components/custom/floating_dock.dart';
import 'package:drift/drift.dart';
import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/database/shelves_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/shelves/shelves_screen.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/test_helpers.dart';

class RecordingStackRouter implements StackRouter {
  PageRouteInfo<Object?>? lastRoute;

  @override
  Future<dynamic> navigate(PageRouteInfo route, {OnNavigationFailure? onFailure}) async {
    lastRoute = route;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Database db;
  late ShelvesDao shelvesDao;
  late FicsDao ficsDao;

  setUp(() {
    db = createInMemoryDatabase();
    shelvesDao = db.shelvesDao;
    ficsDao = db.ficsDao;

    getIt.registerSingleton<Database>(db);
    getIt.registerSingleton<ShelvesDao>(shelvesDao);
    getIt.registerSingleton<FicsDao>(ficsDao);
    getIt.registerSingleton<ErrorReporter>(ErrorReporter());
  });

  tearDown(() async {
    await db.close();
    await getIt.reset();
  });

  testWidgets('renders shelf cards with stats and preview fics', (tester) async {
    final shelf = await shelvesDao.createShelf(
      const ShelfCompanion(
        id: Value('shelf-1'),
        name: Value('Favorites'),
        description: Value('Top shelf'),
        color: Value('red'),
        icon: Value('favorite'),
      ),
    );

    await db
        .into(db.fics)
        .insert(
          FicsCompanion.insert(
            id: const Value('fic-1'),
            title: 'Preview Fic',
            author: 'Author',
            words: 1200,
            status: .complete,
            readStatus: .reading,
          ),
        );
    await shelvesDao.assignFicToShelf('fic-1', shelf.id);

    await tester.pumpWidget(const MaterialApp(home: ShelvesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Top shelf'), findsOneWidget);
    expect(find.textContaining('Fics 1'), findsOneWidget);
    expect(find.textContaining('Reading 1'), findsOneWidget);
    expect(find.byType(FicCover), findsOneWidget);
  });

  testWidgets('empty state renders when there are no shelves', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ShelvesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No shelves yet'), findsOneWidget);
    expect(find.byType(StickyActionBar), findsOneWidget);
    expect(find.text('Add Shelf'), findsOneWidget);
  });

  testWidgets('add flow creates a new shelf', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ShelvesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Shelf'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextFormField).first);
    await tester.enterText(find.byType(TextFormField).first, 'Created Shelf');
    await tester.tap(find.text('Create Shelf'));
    await tester.pumpAndSettle();

    expect(find.text('Created Shelf'), findsOneWidget);
  });

  testWidgets('edit flow updates and deletes a shelf', (tester) async {
    await shelvesDao.createShelf(
      const ShelfCompanion(id: Value('shelf-1'), name: Value('Editable Shelf')),
    );

    await tester.pumpWidget(const MaterialApp(home: ShelvesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.edit_rounded));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextFormField).first);
    await tester.enterText(find.byType(TextFormField).first, 'Renamed Shelf');
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    expect(find.text('Renamed Shelf'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.edit_rounded));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byIcon(Icons.delete_forever_rounded));
    await tester.tap(find.byIcon(Icons.delete_forever_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Renamed Shelf'), findsNothing);
  });

  testWidgets('tapping a shelf card navigates to the library route', (tester) async {
    await shelvesDao.createShelf(
      const ShelfCompanion(id: Value('shelf-1'), name: Value('Favorites')),
    );

    final router = RecordingStackRouter();

    await tester.pumpWidget(
      MaterialApp(
        home: StackRouterScope(controller: router, stateHash: 0, child: const ShelvesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorites'));
    await tester.pump();

    final capturedRoute = router.lastRoute;
    expect(capturedRoute, isA<LibraryRoute>());
    expect((capturedRoute as LibraryRoute).args?.shelf, 'shelf-1');
  });
}
